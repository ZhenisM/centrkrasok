import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:dio/dio.dart';
import 'package:centrkrasok/bitrix/bitrix_service.dart';
import 'package:centrkrasok/customer/customer.dart';
import 'package:centrkrasok/cart/cart_api_service.dart';
import 'package:centrkrasok/cart/cart_local_store.dart';
import 'package:centrkrasok/cart/models/cart_model.dart';
import 'package:centrkrasok/common/kz_phone.dart';
import 'package:centrkrasok/common/call_recording_service.dart';
import 'package:centrkrasok/customer/lead_form/paint_form_model.dart';
import 'package:centrkrasok/customer/lead_form/paint_form_schema.dart';
import 'package:centrkrasok/customer/lead_form/paint_form_section.dart';
import 'package:centrkrasok/recording/assist_overlay.dart';
import 'package:centrkrasok/recording/foursell_fields.dart';
import 'package:centrkrasok/recording/lead_form_recording_bridge.dart';

/// Результат: true — лид создан; String — номер телефона: такой контакт
/// уже есть в Bitrix24, нужно открыть «Поиск клиента» с этим номером
/// (как на сайте: предупреждение → страница поиска существующего клиента).
Future<Object?> showNewCustomerDialog(BuildContext context) {
  return showModalBottomSheet<Object>(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFFF3F2F7),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (_) => const NewCustomerSheet(),
  );
}

class NewCustomerSheet extends StatefulWidget {
  const NewCustomerSheet({super.key});

  @override
  State<NewCustomerSheet> createState() => _NewCustomerSheetState();
}

class _NewCustomerSheetState extends State<NewCustomerSheet> {
  final _formKey          = GlobalKey<FormState>();
  final _nameController   = TextEditingController();
  final _phoneController  = TextEditingController();
  final _commentController = TextEditingController();
  /// Полная анкета (как CRM-форма №125 «ЛИД-Анкета краски» на сайте).
  final _form = PaintFormData();

  /// Изменения полей и этап анкеты → в консультацию 4sell; принятые
  /// предложения 4sell → обратно в анкету.
  late final LeadFormRecordingBridge _recBridge = LeadFormRecordingBridge(
    data: _form,
    extra: () => FsExtra(
      name: _nameController.text,
      phone: KzPhone.isComplete(_phoneController.text)
          ? KzPhone.e164(_phoneController.text)
          : _phoneController.text,
      designer: _type == CustomerType.designer,
      designerChosen: _typeChosen,
      setName: (v) => _nameController.text = v,
      setPhone: (v) {
        final digits = KzPhone.national(v);
        _phoneController.text = digits.length == 10 ? KzPhone.format(digits) : v;
      },
      setDesigner: (d) {
        _typeChosen = true;
        if (mounted) setState(() => _type = d ? CustomerType.designer : CustomerType.client);
      },
    ),
  );

  final _bitrixService  = BitrixService(dio: Dio());
  final _cartApiService = CartApiService(dio: Dio());

  CustomerType _type     = CustomerType.client;
  /// Тип контакта выбран менеджером (а не стоит по умолчанию).
  bool _typeChosen = false;
  bool         _loading  = false;
  String?      _error;

  List<CustomerSearchResult>? _existingMatches;

  // Проверка номера сразу после ввода, без нажатия «Создать».
  Timer? _phoneDebounce;
  String? _checkedPhone;   // номер, который уже проверили (чтобы не спрашивать дважды)
  bool _checkingPhone = false;

  /// true — запись начала именно эта анкета (автостарт при открытии).
  bool _ownsRecording = false;
  /// true — разговор продолжается (лид создан или клиент уже есть в
  /// Битрикс24): при закрытии анкеты запись не останавливаем.
  bool _recordingHandedOff = false;

  @override
  void initState() {
    super.initState();
    _phoneController.addListener(_onPhoneChanged);
    // Запись разговора стартует сама при открытии анкеты (если её ещё не
    // включили кнопкой «Записать разговор»).
    CallRecordingService.instance.startForLeadForm().then((started) {
      _ownsRecording = started;
      if (mounted) _recBridge.start();
      // Анкету могли закрыть раньше, чем стартовал микрофон.
      if (started && !mounted && !_recordingHandedOff) {
        CallRecordingService.instance.stop(reason: 'lead_form_closed');
      }
    });
  }

  void _onPhoneChanged() {
    _phoneDebounce?.cancel();
    final text = _phoneController.text;
    if (!KzPhone.isComplete(text)) {
      if (_checkingPhone) setState(() => _checkingPhone = false);
      return;
    }
    final phone = KzPhone.e164(text);
    if (phone == _checkedPhone) return;
    _phoneDebounce = Timer(const Duration(milliseconds: 300), () => _checkPhone(phone));
  }

  /// Номер введён полностью — ищем контакт в Bitrix24. Нашёлся: предупреждаем
  /// и сразу открываем «Поиск клиента» с этим номером, имя вводить не нужно.
  Future<void> _checkPhone(String phone) async {
    setState(() => _checkingPhone = true);
    List<CustomerSearchResult> matches;
    try {
      matches = await _bitrixService.searchContactsByPhone(phone);
    } catch (_) {
      // Нет сети или Bitrix24 не ответил — проверим ещё раз при «Создать».
      if (mounted) setState(() => _checkingPhone = false);
      return;
    }
    if (!mounted) return;
    // Пока искали, номер успели изменить — этот ответ уже не актуален.
    if (KzPhone.e164(_phoneController.text) != phone) return;
    _checkedPhone = phone;
    setState(() => _checkingPhone = false);
    if (matches.isNotEmpty) await _goToExisting(phone);
  }

  Future<void> _goToExisting(String phone) async {
    FocusScope.of(context).unfocus();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Клиент уже существует'),
        content: const Text('Контакт с таким номером телефона есть в Битрикс24. '
            'Вы будете перенаправлены на страницу поиска существующего клиента.'),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: const Color(0xFF4CAF50)),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    // Разговор с существующим клиентом продолжается — запись идёт дальше,
    // корзину привяжет экран поиска клиента.
    _recordingHandedOff = true;
    if (mounted) Navigator.of(context).pop(phone);
  }

  @override
  void dispose() {
    _recBridge.dispose();
    // Закрыли анкету, не отправив, а запись запустила сама анкета —
    // разговора не было, останавливаем. Начатую кнопкой — не трогаем.
    if (_ownsRecording && !_recordingHandedOff) {
      CallRecordingService.instance.stop(reason: 'lead_form_closed');
    }
    _form.dispose();
    _phoneDebounce?.cancel();
    _phoneController.removeListener(_onPhoneChanged);
    _nameController.dispose();
    _phoneController.dispose();
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final formError = _form.validate();
    if (formError != null) {
      setState(() => _error = formError);
      return;
    }

    setState(() { _loading = true; _error = null; _existingMatches = null; });

    final name  = _nameController.text.trim();
    final phone = KzPhone.e164(_phoneController.text); // +77770150595

    try {
      final matches = await _bitrixService.searchContactsByPhone(phone);
      if (matches.isNotEmpty) {
        setState(() => _loading = false);
        if (!mounted) return;
        await _goToExisting(phone);
        return;
      }

      // Ответственный — менеджер, авторизованный в приложении. user_id
      // из prons.kz не совпадает с ID в Bitrix24, поэтому ищем по ФИО.
      // Ищем до создания контакта: и контакт, и лид — на него.
      final managerName = await CustomerStorage.currentManagerName();
      final managerId = managerName != null
          ? await _bitrixService.findUserIdByName(managerName)
          : null;
      final contactId = await _bitrixService.createContact(
        name: name,
        phone: phone,
        managerId: managerId,
        extraFields: _form.contactFields(),
      );

      // «Ответственный менеджер» (список фамилий в лиде) — на сайте менеджер
      // выбирал себя на шаге 2; здесь — авторизованный менеджер автоматически.
      final responsibleId = pfResponsibleId(managerName);
      final communicationId = CallRecordingService.instance.currentCommunicationId;
      final leadId = await _bitrixService.createLead(
        contactId: contactId,
        name: name,
        phone: phone,
        type: _type,
        comment: _commentController.text.trim(),
        managerId: managerId,
        title: _form.leadTitle,
        communicationId: communicationId,
        extraFields: {
          ..._form.leadFields(),
          if (responsibleId != null) PfF.responsible: [responsibleId],
        },
      );
      _recordingHandedOff = true;

      // Запись НЕ останавливается: разговор пишется дальше — до оформления
      // заказа или остановки кнопкой. Связь лида с записью — ORIGIN_ID.
      if (communicationId != null) {
        unawaited(CallRecordingService.instance.onLeadCreated(
          leadId: leadId,
          contactId: contactId,
          sessionId: communicationId,
        ));
      }

      final customer = Customer(
        contactId: contactId,
        isCompany: false,
        leadId: leadId,
        name: name,
        phone: phone,
        type: _type,
        selectedAt: DateTime.now(),
      );
      await _finalizeCustomerSelection(customer);
    } on NoInternetException {
      setState(() { _error = 'Нет интернета'; _loading = false; });
    } catch (e) {
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  Future<void> _selectExisting(CustomerSearchResult match) async {
    // Разговор с существующим клиентом продолжается — запись идёт дальше.
    _recordingHandedOff = true;
    setState(() { _loading = true; _error = null; });
    final customer = Customer(
      contactId: match.contactId,
      isCompany: false,
      leadId: null,
      name: match.name,
      lastName: match.lastName,
      phone: match.phone,
      type: _type,
      selectedAt: DateTime.now(),
    );
    try {
      await _finalizeCustomerSelection(customer);
    } on NoInternetException {
      setState(() { _error = 'Нет интернета'; _loading = false; });
    } catch (e) {
      setState(() { _error = 'Не удалось создать корзину'; _loading = false; });
    }
  }

  Future<void> _finalizeCustomerSelection(Customer customer) async {
    await CustomerStorage.setActive(customer);

    final managerId = await CustomerStorage.currentManagerId();
    if (managerId == null) {
      throw CartApiException('Не удалось определить менеджера (не авторизован)');
    }
    final basketId = await _cartApiService.createCart(managerId: managerId, customer: customer);
    await CartLocalStore.upsertCart(
      Cart(
        id: basketId,
        title: customer.fullName,
        status: CartStatus.inProgress,
        dateCreate: DateTime.now(),
        clientInfo: customer.toMultibasketsClientInfo(),
      ),
      makeCurrent: true,
    );
    // Идёт запись — привязываем её к корзине нового клиента (анкета
    // переносится в эту корзину).
    await CallRecordingService.instance.onActiveCartChanged(basketId);

    if (!mounted) return;
    Navigator.of(context).pop(true);
    Navigator.of(context).pushReplacementNamed('/products-list');
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        color: const Color(0xFFF3F2F7),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
          child: _existingMatches != null
              ? _buildExistingMatches()
              : _buildForm(),
        ),
      ),
    );
  }

  // -------------------------------------------------------
  // Форма анкеты
  // -------------------------------------------------------
  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          // Хвостик
          Center(
            child: Container(
              width: 36, height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Заголовок и кнопка закрытия
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Анкета лида',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
              ),
              _closeButton(),
            ],
          ),
          const SizedBox(height: 20),

          // Предложения и подсказки 4sell по ходу разговора.
          const FsAssistPanel(),

          // Имя
          _WhiteInput(
            controller: _nameController,
            hint: 'Имя *',
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Укажите имя' : null,
          ),
          const SizedBox(height: 10),

          // Телефон
          _WhiteInput(
            controller: _phoneController,
            hint: 'Телефон *  ${KzPhone.hint}',
            keyboardType: TextInputType.phone,
            inputFormatters: [KzPhoneInputFormatter()],
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Укажите телефон';
              if (!KzPhone.isComplete(v)) return 'Введите номер полностью: ${KzPhone.hint}';
              return null;
            },
          ),
          if (_checkingPhone)
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 6, 20, 0),
              child: Row(children: [
                SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 2)),
                SizedBox(width: 8),
                Text('Проверяю, есть ли такой клиент…', style: TextStyle(fontSize: 12, color: Colors.black54)),
              ]),
            ),
          const SizedBox(height: 16),

          // Тип клиента
          const Text(
            'Тип клиента',
            style: TextStyle(fontSize: 14, color: Colors.black54, fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
            ),
            child: Row(children: [
              Expanded(child: _RadioChip(
                label: 'Клиент',
                selected: _type == CustomerType.client,
                onTap: () => setState(() { _type = CustomerType.client; _typeChosen = true; }),
              )),
              Expanded(child: _RadioChip(
                label: 'Дизайнер',
                selected: _type == CustomerType.designer,
                onTap: () => setState(() { _type = CustomerType.designer; _typeChosen = true; }),
              )),
            ]),
          ),
          const SizedBox(height: 16),

          // Полная анкета: что красим, материалы, помещения, квадратура,
          // стадия ремонта, возраст, психотип, источник и т.д.
          PaintFormSection(data: _form),
          const SizedBox(height: 10),

          // Комментарий
          _WhiteInput(
            controller: _commentController,
            hint: 'Комментарий',
            maxLines: 3,
            borderRadius: 16,
          ),

          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 13)),
          ],

          const SizedBox(height: 20),

          // Кнопка создать
          GestureDetector(
            onTap: _loading ? null : _submit,
            child: Container(
              height: 52,
              decoration: BoxDecoration(
                color: const Color(0xFF4CAF50),
                borderRadius: BorderRadius.circular(28),
              ),
              alignment: Alignment.center,
              child: _loading
                  ? const SizedBox(
                      width: 22, height: 22,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Text(
                      'Создать',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  /// Крестик в круге: закрыть анкету. Запись разговора, начатая анкетой,
  /// при этом останавливается (см. dispose), лид не создаётся.
  Widget _closeButton() => Tooltip(
        message: 'Закрыть анкету',
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: _loading ? null : () => Navigator.of(context).maybePop(),
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.black26),
            ),
            child: const Icon(Icons.close, size: 20, color: Colors.black54),
          ),
        ),
      );

  // -------------------------------------------------------
  // Найден существующий клиент
  // -------------------------------------------------------
  Widget _buildExistingMatches() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(
          child: Container(
            width: 36, height: 4,
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        const Text(
          'Клиент с таким номером уже существует',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ..._existingMatches!.map((m) => Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _InfoRow(label: 'Имя', value: m.fullName),
            _InfoRow(label: 'Телефон', value: m.phone),
            const SizedBox(height: 4),
            GestureDetector(
              onTap: _loading ? null : () => _selectExisting(m),
              child: Container(
                height: 46,
                margin: const EdgeInsets.only(bottom: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFF4CAF50),
                  borderRadius: BorderRadius.circular(28),
                ),
                alignment: Alignment.center,
                child: _loading
                    ? const SizedBox(
                        width: 20, height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Text(
                        'Выбрать',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                      ),
              ),
            ),
          ]),
        )),
        if (_error != null) ...[
          const SizedBox(height: 8),
          Text(_error!, style: const TextStyle(color: Colors.red, fontSize: 13)),
        ],
        const SizedBox(height: 4),
        GestureDetector(
          onTap: _loading ? null : () => setState(() => _existingMatches = null),
          child: Container(
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(28),
            ),
            alignment: Alignment.center,
            child: const Text(
              'Отмена',
              style: TextStyle(fontSize: 15, color: Colors.black87, fontWeight: FontWeight.w500),
            ),
          ),
        ),
      ],
    );
  }
}

// -------------------------------------------------------
// Белый инпут без бордера, полукруглый
// -------------------------------------------------------
class _WhiteInput extends StatelessWidget {
  const _WhiteInput({
    required this.controller,
    required this.hint,
    this.keyboardType = TextInputType.text,
    this.maxLines = 1,
    this.borderRadius = 28.0,
    this.validator,
    this.inputFormatters,
  });

  final TextEditingController controller;
  final List<TextInputFormatter>? inputFormatters;
  final String hint;
  final TextInputType keyboardType;
  final int maxLines;
  final double borderRadius;
  final String? Function(String?)? validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      maxLines: maxLines,
      validator: validator,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: Colors.grey.shade400),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(borderRadius),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(borderRadius),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(borderRadius),
          borderSide: const BorderSide(color: Color(0xFF4CAF50), width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(borderRadius),
          borderSide: const BorderSide(color: Colors.red, width: 1),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(borderRadius),
          borderSide: const BorderSide(color: Colors.red, width: 1.5),
        ),
      ),
    );
  }
}

// -------------------------------------------------------
// Радио-чип переключатель
// -------------------------------------------------------
class _RadioChip extends StatelessWidget {
  const _RadioChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF4CAF50) : Colors.white,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: selected ? Colors.white : Colors.black54,
          ),
        ),
      ),
    );
  }
}

// -------------------------------------------------------
// Строка информации в карточке
// -------------------------------------------------------
class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});
  final String label, value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade500)),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontSize: 15)),
      ]),
    );
  }
}
