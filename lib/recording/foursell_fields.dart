import 'package:centrkrasok/customer/lead_form/paint_form_model.dart';
import 'package:centrkrasok/customer/lead_form/paint_form_options.dart';
import 'package:centrkrasok/recording/foursell_field_specs.dart';
import 'package:centrkrasok/recording/foursell_keys.dart';

/// Сопоставление анкеты лида «Красок» (поля Битрикс24 из формы №125) и
/// полей анкеты 4sell (paint-fields.json, kraski-demo-v1).
///
/// В 4sell значения передаются ПОДПИСЯМИ вариантов (как в paint-fields.json),
/// а не ID списков Bitrix. Подписи почти совпадают; расхождения в регистре,
/// пробелах и косых чертах («МДФ/ДСП/ДВП» ↔ «МДФ/ДСП/ДВП/») сводит [_k].
/// Значение, которого нет в вариантах 4sell, считается НЕПРЕДСТАВИМЫМ: его
/// не отправляем, иначе 4sell ответит 422.
///
/// В анкете приложения больше полей, чем в справочнике 4sell (потолок,
/// окна, двери и др. по помещениям) — они уходят только в Битрикс24.
/// Видимость берётся из анкеты: скрытая ветка — это null, как и в лиде.

/// Поля этапа «Данные клиента» (остальные — «Выявление потребности»).
const Set<String> fsClientDataKeys = {
  'contact_type',
  'client_name',
  'client_phone',
  'client_email',
  'client_birthdate',
  'client_iin',
  'client_gender',
  'age_range',
  'psychotype',
  'companions_count',
  'companions_who',
  'lead_title',
  'source',
};

/// Текстовые поля — уходят после паузы в наборе.
bool fsIsTyped(String key) {
  final t = fsFieldByKey[key]?.type;
  return t == 'text' || t == 'tel' || t == 'email';
}

/// Маркер «значение есть, но в вариантах 4sell его нет».
class FsUnrepresentable {
  const FsUnrepresentable();
}

const fsUnrepresentable = FsUnrepresentable();

/// Поля анкеты вне PaintFormData: имя, телефон, тип контакта.
class FsExtra {
  FsExtra({
    required this.name,
    required this.phone,
    required this.designer,
    this.designerChosen = true,
    this.setName,
    this.setPhone,
    this.setDesigner,
  });
  final String name;
  final String phone;
  final bool designer;
  /// Менеджер сам выбрал тип контакта. Пока нет — в 4sell не отправляем:
  /// вариант по умолчанию не должен становиться «ручной правкой».
  final bool designerChosen;
  final void Function(String v)? setName;
  final void Function(String v)? setPhone;
  final void Function(bool designer)? setDesigner;
}

// ---------------------------------------------------------------------
// Подписи
// ---------------------------------------------------------------------

/// Ключ для сравнения подписей: без регистра, пробелов и знаков.
String _k(String s) => s.toLowerCase().replaceAll('ё', 'е').replaceAll(RegExp(r'[^a-zа-я0-9]'), '');

/// Наша подпись → вариант 4sell для [key]. null — такого варианта нет.
String? _norm(String key, String ours) {
  final want = _k(ours);
  for (final o in fsFieldByKey[key]?.options ?? const <String>[]) {
    if (_k(o) == want) return o;
  }
  return null;
}

/// Вариант 4sell → ID варианта нашего поля [field].
String? _idFor(String key, String field, String fsLabel) {
  for (final o in pfOptions[field] ?? const <PfOption>[]) {
    if (_norm(key, o.label) == fsLabel) return o.id;
  }
  return null;
}

List<String> _ordered(String key, Iterable<String> labels) {
  final opts = fsFieldByKey[key]?.options ?? const [];
  final set = labels.toSet();
  return [for (final o in opts) if (set.contains(o)) o];
}

List<String> _asList(Object? v) =>
    v is List ? v.map((e) => e.toString()).toList() : (v == null ? <String>[] : [v.toString()]);

// ---------------------------------------------------------------------
// Привязки полей
// ---------------------------------------------------------------------

typedef _Read = Object? Function(PaintFormData d, FsExtra x);
typedef _Write = bool Function(PaintFormData d, FsExtra x, Object? v);
typedef _Vis = bool Function(PaintFormData d);
typedef _Reveal = void Function(PaintFormData d);

class _Binding {
  const _Binding(this.key, {required this.read, required this.write, this.visible, this.reveal});
  final String key;
  final _Read read;
  final _Write write;
  final _Vis? visible;
  final _Reveal? reveal;
}

bool _always(PaintFormData d) => true;

/// Поле анкеты [field] ↔ ключ 4sell [key]. Тип связки выбирается по тому,
/// один вариант у нас / у 4sell или несколько.
_Binding _choice(String key, String field) {
  final fsMulti = fsFieldByKey[key]?.type == 'checkbox';
  final ourSingle = pfSingleUi.contains(field);
  return _Binding(
    key,
    visible: (d) => d.visible(field),
    reveal: (d) => d.reveal(field),
    read: (d, x) {
      final ids = d.selected(field);
      if (ids.isEmpty) return null;
      final labels = <String>[];
      for (final o in pfOptions[field] ?? const <PfOption>[]) {
        if (!ids.contains(o.id)) continue;
        final n = _norm(key, o.label);
        if (n == null) return fsUnrepresentable;
        labels.add(n);
      }
      if (fsMulti) return _ordered(key, labels);
      // У 4sell один вариант, а у нас отмечено несколько — не представимо.
      return labels.length == 1 ? labels.first : fsUnrepresentable;
    },
    write: (d, x, v) {
      var list = _asList(v);
      // 4sell предлагает несколько вариантов в поле, где у нас один: берём первый.
      if (ourSingle && list.length > 1) list = [list.first];
      final ids = <String>{};
      for (final l in list) {
        final id = _idFor(key, field, l);
        if (id == null) return false;
        ids.add(id);
      }
      if (ids.isEmpty) {
        d.sel.remove(field);
      } else {
        d.sel[field] = ids;
      }
      return true;
    },
  );
}

_Binding _text(String key, String Function(PaintFormData d) get, void Function(PaintFormData d, String v) set) =>
    _Binding(
      key,
      read: (d, x) {
        final v = get(d).trim();
        return v.isEmpty ? null : v;
      },
      write: (d, x, v) {
        set(d, v?.toString() ?? '');
        return true;
      },
    );

final _isoDate = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

final List<_Binding> _bindings = _buildBindings();

List<_Binding> _buildBindings() {
  final b = <_Binding>[
    _Binding(
      'contact_type',
      read: (d, x) => x.designerChosen ? _norm('contact_type', x.designer ? 'Дизайнер' : 'Клиенты') : null,
      write: (d, x, v) {
        if (x.setDesigner == null) return false;
        if (v == null) return true; // тип контакта всегда выбран — очищать нечего
        if (v == 'Дизайнер') {
          x.setDesigner!(true);
        } else if (_k(v.toString()).startsWith('клиент')) {
          x.setDesigner!(false);
        } else {
          return false;
        }
        return true;
      },
    ),
    _Binding(
      'client_name',
      read: (d, x) => x.name.trim().isEmpty ? null : x.name.trim(),
      write: (d, x, v) {
        if (x.setName == null) return false;
        x.setName!(v?.toString() ?? '');
        return true;
      },
    ),
    _Binding(
      'client_phone',
      read: (d, x) => x.phone.trim().isEmpty ? null : x.phone.trim(),
      write: (d, x, v) {
        if (x.setPhone == null) return false;
        x.setPhone!(v?.toString() ?? '');
        return true;
      },
    ),
    _text('client_email', (d) => d.email, (d, v) => d.email = v),
    _text('client_iin', (d) => d.iin, (d, v) => d.iin = v),
    _text('lead_title', (d) => d.leadTitle, (d, v) => d.leadTitle = v),
    _Binding(
      'client_birthdate',
      read: (d, x) => d.birthDateIso,
      write: (d, x, v) {
        if (v == null) {
          d.birthDate = null;
          return true;
        }
        final m = _isoDate.firstMatch(v.toString());
        if (m == null) return false;
        d.birthDate = DateTime(int.parse(m.group(1)!), int.parse(m.group(2)!), int.parse(m.group(3)!));
        return true;
      },
    ),
    // «Стадия» (качественный / некачественный лид) в анкете приложения не
    // выбирается: некачественный лид — отдельная форма. Значение 4sell не
    // применяется.
    _Binding('lead_quality_stage', read: (d, x) => null, write: (d, x, v) => false),
    for (final e in fsKeyToField.entries) _choice(e.key, e.value),
  ];

  // Каждое поле 4sell должно быть привязано ровно один раз.
  assert(() {
    final keys = b.map((e) => e.key).toList();
    final missing = fsFieldSpecs.map((f) => f.key).where((k) => !keys.contains(k)).toList();
    final unknown = keys.where((k) => !fsFieldByKey.containsKey(k)).toList();
    return missing.isEmpty && unknown.isEmpty && keys.toSet().length == keys.length;
  }(), 'foursell_fields: привязки не совпадают с paint-fields.json');
  return b;
}

final Map<String, _Binding> _byKey = {for (final x in _bindings) x.key: x};

// ---------------------------------------------------------------------
// Публичное API
// ---------------------------------------------------------------------

/// Текущие значения анкеты в ключах 4sell. В карте есть все 82 ключа:
/// значение по paint-fields.json, null (пусто / скрыто) или [fsUnrepresentable].
Map<String, Object?> fsSnapshot(PaintFormData d, FsExtra x) {
  final out = <String, Object?>{};
  for (final bnd in _bindings) {
    final vis = (bnd.visible ?? _always)(d);
    out[bnd.key] = vis ? bnd.read(d, x) : null;
  }
  return out;
}

/// Видно ли поле в анкете сейчас (иначе автозаполнение его не трогает).
bool fsIsVisible(PaintFormData d, String key) => (_byKey[key]?.visible ?? _always)(d);

/// Записать значение 4sell в анкету. [reveal] — сделать поле видимым
/// (выбрать «Внутри», объект, помещение) — только по решению менеджера.
/// false — значение не подходит к нашей анкете.
bool fsApply(PaintFormData d, FsExtra x, String key, Object? value, {bool reveal = false}) {
  final bnd = _byKey[key];
  if (bnd == null) return false;
  if (!fsValueValid(key, value)) return false;
  if (reveal && value != null) bnd.reveal?.call(d);
  final ok = bnd.write(d, x, value);
  if (ok) d.markExternalChange();
  return ok;
}

/// Значение соответствует типу и вариантам поля по paint-fields.json.
bool fsValueValid(String key, Object? value) {
  final spec = fsFieldByKey[key];
  if (spec == null) return false;
  if (value == null) return true;
  switch (spec.type) {
    case 'radio':
      return value is String && spec.options.contains(value);
    case 'checkbox':
      return value is List && value.every((e) => e is String && spec.options.contains(e));
    case 'date':
      return value is String && _isoDate.hasMatch(value);
    default:
      return value is String;
  }
}

/// Значение для показа менеджеру.
String fsDisplay(Object? v) {
  if (v == null) return '—';
  if (v is List) return v.isEmpty ? '—' : v.join(', ');
  return v.toString();
}

/// Канонический вид для сравнения значений.
String fsCanon(Object? v) {
  if (v == null) return '';
  if (v is List) return v.map((e) => e.toString()).join('\u0001');
  return v.toString();
}
