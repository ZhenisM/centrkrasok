import 'package:flutter/foundation.dart';
import 'package:centrkrasok/customer/lead_form/paint_form_options.dart';
import 'package:centrkrasok/customer/lead_form/paint_form_schema.dart';

/// Условие видимости поля: в поле [field] выбран вариант [id].
class PfCond {
  const PfCond(this.field, this.id);
  final String field;
  final String id;
}

List<PfOption> pfOptionsOf(String field) => pfOptions[field] ?? const [];

/// ID варианта по подписи (без учёта регистра).
String? pfOptionId(String field, String label) {
  final l = label.toLowerCase();
  for (final o in pfOptionsOf(field)) {
    if (o.label.toLowerCase() == l) return o.id;
  }
  return null;
}

String? pfLabel(String field, String id) {
  for (final o in pfOptionsOf(field)) {
    if (o.id == id) return o.label;
  }
  return null;
}

/// Вариант «Другое» в квадратуре — тогда показывается «своё значение».
String? pfOtherId(String field) => pfOptionId(field, 'Другое');

/// ID варианта помещения [room] в поле «Помещение …» объекта.
String? pfRoomId(PfObject o, PfRoomArea ra) => o.rooms == null ? null : pfOptionId(o.rooms!, ra.room);

/// Условия видимости всех полей анкеты (как ветки формы №125 на сайте).
/// Цепочка условий записана целиком: квадратура потолка в гостиной видна,
/// если выбраны «Внутри», «Потолок» и помещение «Гостиная».
final Map<String, List<PfCond>> pfConds = _buildConds();

/// Поля «своё значение» (текст).
final Set<String> pfTextFields = {
  PfF.sourceText,
  for (final o in pfObjects) ...[
    if (o.areaCustom != null) o.areaCustom!,
    for (final ra in o.roomAreas)
      if (ra.custom != null) ra.custom!,
  ],
};

Map<String, List<PfCond>> _buildConds() {
  final m = <String, List<PfCond>>{};
  const inside = PfCond(PfF.where, PfF.whereInside);
  const outside = PfCond(PfF.where, PfF.whereOutside);
  const plaster = PfCond(PfF.where, PfF.wherePlaster);
  const orac = PfCond(PfF.where, PfF.whereOrac);

  for (final f in [
    PfF.gender, PfF.where, PfF.repairStage, PfF.lighting, PfF.age, PfF.psychotype, PfF.segment,
    PfF.coating, PfF.peopleCount, PfF.whoWasWith, PfF.source, PfF.treats, PfF.finalReady,
  ]) {
    m[f] = const [];
  }
  m[PfF.sourceText] = const [PfCond(PfF.source, PfF.sourceOtherId)];
  m[PfF.whatInside] = const [inside];
  m[PfF.outsideType] = const [outside];
  for (final f in [PfF.plasterObject, PfF.plasterMaterial, PfF.plasterReady, PfF.plasterRooms]) {
    m[f] = const [plaster];
  }
  m[PfF.plasterDryArea] = const [plaster, PfCond(PfF.plasterRooms, PfF.plasterDryId)];
  m[PfF.plasterWetArea] = const [plaster, PfCond(PfF.plasterRooms, PfF.plasterWetId)];
  m[PfF.decor] = const [orac];
  m[PfF.decorReady] = const [orac];

  for (final o in pfObjects) {
    final base = [o.inside ? inside : outside, PfCond(o.choiceField, o.choiceId)];
    m[o.material] = base;
    m[o.readiness] = base;
    if (o.rooms != null) m[o.rooms!] = base;
    if (o.special != null) m[o.special!] = base;
    if (o.area != null) {
      m[o.area!] = base;
      final other = pfOtherId(o.area!);
      if (o.areaCustom != null && other != null) m[o.areaCustom!] = [...base, PfCond(o.area!, other)];
    }
    for (final ra in o.roomAreas) {
      final rid = pfRoomId(o, ra);
      if (rid == null) continue;
      final cond = [...base, PfCond(o.rooms!, rid)];
      m[ra.area] = cond;
      final other = pfOtherId(ra.area);
      if (ra.custom != null && other != null) m[ra.custom!] = [...cond, PfCond(ra.area, other)];
    }
  }
  return m;
}

/// Общее поле «Пол клиента» (без пометки КРАСКИ) — его показывает карточка
/// лида; пишем в оба, как «Некачественный лид».
const _gender2Field = 'UF_CRM_1636347555';
const Map<String, String> _gender2 = {'35437': '13555', '35439': '13557', '35441': '13559'};

/// Поле ИИН контакта (то же, что в приложении «Свет»).
const _contactIinField = 'UF_CRM_1548244582';

/// Состояние анкеты «Красок». Значения хранятся по кодам полей лида:
/// выбранные ID вариантов и тексты «своё значение». В лид уходят только
/// видимые поля (скрытые ветки не отправляются, но выбор в них
/// сохраняется — если менеджер вернёт ветку, значения на месте).
class PaintFormData extends ChangeNotifier {
  final Map<String, Set<String>> sel = {};
  final Map<String, String> text = {};
  String email = '';
  DateTime? birthDate;
  String iin = '';
  String leadTitle = '';

  bool isSelected(String field, String id) => sel[field]?.contains(id) ?? false;

  Set<String> selected(String field) => sel[field] ?? const <String>{};

  bool isSingle(String field) => pfSingleUi.contains(field);

  /// Нажатие на вариант: в одиночном поле — выбрать (повторно — снять),
  /// во множественном — отметить / снять отметку.
  void tap(String field, String id) {
    final s = sel.putIfAbsent(field, () => <String>{});
    if (s.contains(id)) {
      s.remove(id);
    } else {
      if (isSingle(field)) s.clear();
      s.add(id);
    }
    if (s.isEmpty) sel.remove(field);
    notifyListeners();
  }

  void clear(String field) {
    sel.remove(field);
    notifyListeners();
  }

  void setText(String field, String v) {
    v.trim().isEmpty ? text.remove(field) : text[field] = v.trim();
  }

  void touch() => notifyListeners();

  /// Растёт, когда значения меняет не менеджер, а 4sell (принятое
  /// предложение): текстовые поля пересоздаются и показывают новое значение.
  int externalRev = 0;
  void markExternalChange() {
    externalRev++;
    notifyListeners();
  }

  /// Поле сейчас видно в анкете.
  bool visible(String field) {
    final conds = pfConds[field];
    if (conds == null) return false;
    for (final c in conds) {
      if (!isSelected(c.field, c.id)) return false;
    }
    return true;
  }

  /// Сделать поле видимым: выбрать все варианты из цепочки условий.
  void reveal(String field) {
    for (final c in pfConds[field] ?? const <PfCond>[]) {
      final s = sel.putIfAbsent(c.field, () => <String>{});
      if (isSingle(c.field)) s.clear();
      s.add(c.id);
    }
  }

  List<PfObject> selectedObjects({required bool inside}) => [
        for (final o in pfObjects)
          if (o.inside == inside && visible(o.material)) o,
      ];

  /// Обязательные поля, как в форме на сайте. null — всё заполнено.
  String? validate() {
    if (selected(PfF.gender).isEmpty) return 'Укажите пол клиента';
    if (selected(PfF.age).isEmpty) return 'Укажите возраст клиента';
    if (selected(PfF.psychotype).isEmpty) return 'Укажите психотип клиента';
    if (iin.trim().isNotEmpty && !RegExp(r'^\d{12}$').hasMatch(iin.trim())) return 'ИИН — 12 цифр';
    if (email.trim().isNotEmpty && !RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email.trim())) {
      return 'Проверьте e-mail';
    }
    return null;
  }

  /// Выбранные ID в порядке вариантов формы.
  List<String> _ordered(String field) {
    final s = selected(field);
    return [for (final o in pfOptionsOf(field)) if (s.contains(o.id)) o.id];
  }

  /// Поля лида (crm.lead.add) из видимой части анкеты.
  Map<String, dynamic> leadFields() {
    final f = <String, dynamic>{};
    for (final field in pfConds.keys) {
      if (!visible(field)) continue;
      if (pfTextFields.contains(field)) {
        final v = text[field];
        if (v == null || v.isEmpty) continue;
        f[field] = pfB24Multiple.contains(field) ? [v] : v;
        continue;
      }
      final ids = _ordered(field);
      if (ids.isEmpty) continue;
      f[field] = pfB24Multiple.contains(field) ? ids : ids.first;
    }
    final g = selected(PfF.gender);
    if (g.isNotEmpty && _gender2[g.first] != null) f[_gender2Field] = _gender2[g.first];
    return f;
  }

  /// Поля контакта (crm.contact.add).
  Map<String, dynamic> contactFields() {
    final f = <String, dynamic>{};
    if (email.trim().isNotEmpty) f['EMAIL'] = [{'VALUE': email.trim(), 'VALUE_TYPE': 'WORK'}];
    if (birthDate != null) f['BIRTHDATE'] = birthDateIso!;
    if (iin.trim().isNotEmpty) f[_contactIinField] = iin.trim();
    return f;
  }

  String? get birthDateIso {
    final d = birthDate;
    if (d == null) return null;
    String two(int v) => v.toString().padLeft(2, '0');
    return '${d.year.toString().padLeft(4, '0')}-${two(d.month)}-${two(d.day)}';
  }
}

/// «Ответственный менеджер» (список фамилий в лиде) — вариант, совпадающий
/// с ФИО авторизованного менеджера (порядок слов не важен). null — нет в списке.
String? pfResponsibleId(String? managerName) {
  if (managerName == null) return null;
  Set<String> words(String s) => s
      .toLowerCase()
      .replaceAll('ё', 'е')
      .split(RegExp(r'\s+'))
      .where((w) => w.isNotEmpty)
      .toSet();
  final want = words(managerName);
  if (want.isEmpty) return null;
  final hits = [
    for (final o in pfOptionsOf(PfF.responsible))
      if (setEquals(words(o.label), want)) o.id,
  ];
  return hits.length == 1 ? hits.first : null;
}
