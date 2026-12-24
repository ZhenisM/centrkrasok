import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:centrkrasok/customer/lead_form/paint_form_model.dart';
import 'package:centrkrasok/customer/lead_form/paint_form_schema.dart';

/// Анкета лида «Красок» (CRM-форма №125 «ЛИД-Анкета краски» на сайте) одним
/// экраном вместо 15 шагов. Что красим → по каждому объекту свой блок:
/// материал, готовность поверхности, помещения и квадратура. Ветки
/// появляются только когда нужны — как условия в форме Битрикс24.
/// Ответственный менеджер не выбирается: это авторизованный менеджер.
class PaintFormSection extends StatelessWidget {
  const PaintFormSection({super.key, required this.data});
  final PaintFormData data;

  static const _green = Color(0xFF4CAF50);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: data,
      builder: (context, _) {
        final inside = data.selectedObjects(inside: true);
        final outside = data.selectedObjects(inside: false);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _section('Данные контакта'),
            _input(hint: 'E-mail', initial: data.email, keyboard: TextInputType.emailAddress,
                onChanged: (v) => data.email = v),
            const SizedBox(height: 8),
            _BirthDateField(data: data),
            const SizedBox(height: 8),
            _input(hint: 'ИИН (12 цифр)', initial: data.iin, keyboard: TextInputType.number,
                formatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(12)],
                onChanged: (v) => data.iin = v),
            const SizedBox(height: 8),
            _input(hint: 'Название лида (необязательно)', initial: data.leadTitle,
                onChanged: (v) => data.leadTitle = v),

            _section('Пол клиента', required: true),
            _chips(PfF.gender),

            _section('Где красим'),
            _chips(PfF.where),

            if (data.visible(PfF.whatInside)) ...[
              _section('Что красим внутри'),
              _chips(PfF.whatInside),
              for (final o in inside) _objectCard(o),
            ],

            if (data.visible(PfF.outsideType)) ...[
              _section('Что красим снаружи'),
              _chips(PfF.outsideType),
              for (final o in outside) _objectCard(o),
            ],

            if (data.visible(PfF.plasterObject)) _plasterCard(),

            if (data.visible(PfF.decor))
              _card('ORAC Декор', [
                _label('Выбор декора'),
                _field(PfF.decor, title: 'Выбор декора'),
                const SizedBox(height: 10),
                _label('Готовность к покупке'),
                _chips(PfF.decorReady),
              ]),

            _section('Стадия ремонта'),
            _field(PfF.repairStage, title: 'Стадия ремонта'),
            _section('Освещение в комнатах'),
            _chips(PfF.lighting),

            _section('Возраст клиента', required: true),
            _chips(PfF.age),
            _section('Психотип клиента', required: true),
            _chips(PfF.psychotype),

            _section('Сегмент'),
            _chips(PfF.segment),
            _section('Тип покрытия'),
            _chips(PfF.coating),

            _section('Сколько человек было с клиентом'),
            _field(PfF.peopleCount, title: 'Сколько человек было с клиентом'),
            _section('Кто был с клиентом'),
            _field(PfF.whoWasWith, title: 'Кто был с клиентом'),

            _section('Откуда пришёл клиент'),
            _field(PfF.source, title: 'Откуда пришёл клиент', forcePicker: true),
            if (data.visible(PfF.sourceText)) ...[
              const SizedBox(height: 8),
              _input(hint: 'Источник — своё значение', initial: data.text[PfF.sourceText],
                  onChanged: (v) => data.setText(PfF.sourceText, v)),
            ],

            _section('Угости клиента — предпочтения'),
            _field(PfF.treats, title: 'Предпочтения клиента'),

            _section('Готовность клиента к покупке'),
            _chips(PfF.finalReady),
            const SizedBox(height: 16),
          ],
        );
      },
    );
  }

  // ── блоки ──────────────────────────────────────────────────────────

  /// Блок объекта: материал, готовность, помещения, квадратура.
  Widget _objectCard(PfObject o) {
    final rooms = o.rooms;
    return _card(o.label, [
      _label('Исходный материал'),
      _field(o.material, title: 'Исходный материал — ${o.label}'),
      const SizedBox(height: 10),
      _label('Подготовлена ли поверхность'),
      _field(o.readiness, title: 'Готовность поверхности — ${o.label}'),
      if (rooms != null) ...[
        const SizedBox(height: 10),
        _label('Помещения'),
        _chips(rooms),
      ],
      if (o.area != null) ...[
        const SizedBox(height: 10),
        _label('Квадратура'),
        _field(o.area!, title: 'Квадратура — ${o.label}', forcePicker: true),
        if (o.areaCustom != null && data.visible(o.areaCustom!))
          _number('Своя квадратура, м²', o.areaCustom!),
      ],
      for (final ra in o.roomAreas)
        if (data.visible(ra.area)) ...[
          const SizedBox(height: 10),
          _label('Квадратура — ${ra.room}'),
          _field(ra.area, title: 'Квадратура ${o.label.toLowerCase()} — ${ra.room}', forcePicker: true),
          if (ra.custom != null && data.visible(ra.custom!))
            _number('Своя квадратура, м² — ${ra.room}', ra.custom!),
        ],
      if (o.special != null) ...[
        const SizedBox(height: 10),
        _label('Особые условия'),
        _field(o.special!, title: 'Особые условия — ${o.label}'),
      ],
    ]);
  }

  Widget _plasterCard() => _card('Штукатурим', [
        _label('Какой объект штукатурим'),
        _chips(PfF.plasterObject),
        const SizedBox(height: 10),
        _label('Материал поверхности'),
        _field(PfF.plasterMaterial, title: 'Материал поверхности — штукатурка'),
        const SizedBox(height: 10),
        _label('Готовность поверхности к штукатурке'),
        _chips(PfF.plasterReady),
        const SizedBox(height: 10),
        _label('Помещение'),
        _chips(PfF.plasterRooms),
        if (data.visible(PfF.plasterDryArea)) ...[
          const SizedBox(height: 10),
          _label('Квадратура — сухое помещение'),
          _field(PfF.plasterDryArea, title: 'Квадратура — сухое помещение', forcePicker: true),
        ],
        if (data.visible(PfF.plasterWetArea)) ...[
          const SizedBox(height: 10),
          _label('Квадратура — мокрая зона'),
          _field(PfF.plasterWetArea, title: 'Квадратура — мокрая зона', forcePicker: true),
        ],
      ]);

  Widget _card(String title, List<Widget> children) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 12),
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        decoration: BoxDecoration(
          color: const Color(0xFFFAFAFC),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.black12),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w700, color: Colors.black87)),
          const SizedBox(height: 10),
          ...children,
        ]),
      );

  // ── элементы ────────────────────────────────────────────────────────

  /// Заголовок блока; обязательные — с красной звёздочкой.
  Widget _section(String title, {bool required = false}) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 8),
        child: Text.rich(TextSpan(
          text: title,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Colors.black87),
          children: [
            if (required)
              const TextSpan(text: ' *', style: TextStyle(color: Color(0xFFE53935), fontWeight: FontWeight.w700)),
          ],
        )),
      );

  Widget _label(String t) => Padding(
        padding: const EdgeInsets.only(bottom: 6),
        child: Text(t, style: const TextStyle(fontSize: 13.5, color: Colors.black54)),
      );

  Widget _chip(String label, bool selected, VoidCallback onTap) => GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: selected ? _green : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: selected ? _green : Colors.black12),
          ),
          child: Text(label, style: TextStyle(fontSize: 14, color: selected ? Colors.white : Colors.black87)),
        ),
      );

  /// Все варианты кнопками (для главных выборов: где, что, помещения).
  Widget _chips(String field) => Wrap(spacing: 8, runSpacing: 8, children: [
        for (final o in pfOptionsOf(field))
          _chip(o.label, data.isSelected(field, o.id), () => data.tap(field, o.id)),
      ]);

  /// Списки длиннее этого — выбор в отдельном окне, короткие — кнопками.
  static const _inlineMax = 6;

  Widget _field(String field, {required String title, bool forcePicker = false}) {
    if (forcePicker || pfOptionsOf(field).length > _inlineMax) {
      return _PickerField(data: data, field: field, title: title);
    }
    return _chips(field);
  }

  Widget _number(String hint, String field) => Padding(
        padding: const EdgeInsets.only(top: 8),
        child: _input(
          hint: hint,
          initial: data.text[field],
          keyboard: const TextInputType.numberWithOptions(decimal: true),
          formatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))],
          onChanged: (v) => data.setText(field, v),
        ),
      );

  Widget _input({
    required String hint,
    String? initial,
    TextInputType keyboard = TextInputType.text,
    List<TextInputFormatter>? formatters,
    required ValueChanged<String> onChanged,
  }) =>
      TextFormField(
        // Пересоздаётся только при изменениях от 4sell (externalRev), а не на
        // каждый символ — фокус при наборе не теряется.
        key: ValueKey('$hint#${data.externalRev}'),
        initialValue: initial,
        keyboardType: keyboard,
        inputFormatters: formatters,
        onChanged: onChanged,
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: Colors.grey.shade400),
          filled: true,
          fillColor: Colors.white,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(24), borderSide: BorderSide.none),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(24),
            borderSide: const BorderSide(color: _green, width: 1.5),
          ),
        ),
      );
}

/// Поле-кнопка: показывает выбранное, по нажатию открывает окно со списком.
class _PickerField extends StatelessWidget {
  const _PickerField({required this.data, required this.field, required this.title});
  final PaintFormData data;
  final String field;
  final String title;

  static const _green = Color(0xFF4CAF50);

  bool get _multi => !data.isSingle(field);

  String? _value() {
    final sel = data.selected(field);
    final labels = [for (final o in pfOptionsOf(field)) if (sel.contains(o.id)) o.label];
    return labels.isEmpty ? null : labels.join(', ');
  }

  Future<void> _open(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.8),
        child: AnimatedBuilder(
          animation: data,
          builder: (ctx, _) {
            final opts = pfOptionsOf(field);
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 8, 8),
                  child: Row(children: [
                    Expanded(child: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w600))),
                    if (_value() != null)
                      TextButton(onPressed: () => data.clear(field), child: const Text('Сбросить')),
                  ]),
                ),
                const Divider(height: 1),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: opts.length,
                    itemBuilder: (_, i) {
                      final o = opts[i];
                      final selected = data.isSelected(field, o.id);
                      if (_multi) {
                        return CheckboxListTile(
                          value: selected,
                          activeColor: _green,
                          title: Text(o.label),
                          onChanged: (_) => data.tap(field, o.id),
                        );
                      }
                      return ListTile(
                        title: Text(o.label),
                        trailing: selected ? const Icon(Icons.check, color: _green) : null,
                        onTap: () {
                          if (!selected) data.tap(field, o.id);
                          Navigator.pop(ctx); // один вариант — закрываем сразу
                        },
                      );
                    },
                  ),
                ),
                if (_multi)
                  SafeArea(
                    top: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                      child: SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _green,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                          ),
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Готово', style: TextStyle(fontSize: 16)),
                        ),
                      ),
                    ),
                  )
                else
                  const SafeArea(top: false, child: SizedBox(height: 8)),
              ],
            );
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final v = _value();
    return GestureDetector(
      onTap: () => _open(context),
      child: Container(
        constraints: const BoxConstraints(minHeight: 46),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: v != null ? _green : Colors.transparent),
        ),
        child: Row(children: [
          Expanded(
            child: Text(v ?? 'Выбрать',
                style: TextStyle(fontSize: 15, color: v == null ? Colors.grey.shade400 : Colors.black87)),
          ),
          const Icon(Icons.expand_more, color: Colors.black38),
        ]),
      ),
    );
  }
}

class _BirthDateField extends StatelessWidget {
  const _BirthDateField({required this.data});
  final PaintFormData data;

  @override
  Widget build(BuildContext context) {
    final d = data.birthDate;
    final text = d == null
        ? 'Дата рождения'
        : '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';
    return GestureDetector(
      onTap: () async {
        final now = DateTime.now();
        final picked = await showDatePicker(
          context: context,
          initialDate: d ?? DateTime(now.year - 35, now.month, now.day),
          firstDate: DateTime(1920),
          lastDate: now,
          helpText: 'Дата рождения',
        );
        if (picked != null) {
          data.birthDate = picked;
          data.touch();
        }
      },
      child: Container(
        height: 46,
        padding: const EdgeInsets.symmetric(horizontal: 18),
        alignment: Alignment.centerLeft,
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(24)),
        child: Row(children: [
          Expanded(
              child: Text(text,
                  style: TextStyle(fontSize: 15, color: d == null ? Colors.grey.shade400 : Colors.black87))),
          if (d != null)
            GestureDetector(
              onTap: () {
                data.birthDate = null;
                data.touch();
              },
              child: const Icon(Icons.close, size: 18, color: Colors.black38),
            )
          else
            const Icon(Icons.calendar_today_outlined, size: 18, color: Colors.black38),
        ]),
      ),
    );
  }
}
