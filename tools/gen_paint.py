"""Генератор справочников анкеты «Красок» для приложения centrkrasok.

Источники:
  form_fields.json  — поля 15 шагов CRM-формы №125 (разобраны из HTML);
  lead_fields.json  — crm.lead.fields портала abis.bitrix24.kz;
  paint-fields.json — справочник 4sell (82 поля, kraski-demo-v1).

Пишет:
  lib/customer/lead_form/paint_form_options.dart
  lib/customer/lead_form/paint_form_schema.dart
  lib/recording/foursell_field_specs.dart
  lib/recording/foursell_keys.dart
"""
import json
import re
import sys

B24, OUT = sys.argv[1], sys.argv[2]
F = json.load(open(f'{B24}/lead_fields.json'))['result']
FF = [f for f in json.load(open(f'{B24}/form_fields.json')) if f['type'] != 'agreement']
P = json.load(open(f'{B24}/paint-fields.json'))


def norm(s):
    return re.sub(r'[^а-яa-z0-9/]', '', s.lower().replace('ё', 'е').replace('\xa0', ' '))


def dq(s):
    return "'" + s.replace('\\', '\\\\').replace("'", "\\'").replace('$', '\\$') + "'"


by_label = {}
for f in FF:
    by_label[norm(f['label'])] = f


def fld(label):
    f = by_label.get(norm(label))
    if f is None:
        raise SystemExit(f'нет поля формы: {label}')
    return f


def code(label):
    c = fld(label)['code']
    if not c:
        raise SystemExit(f'у поля нет кода: {label}')
    return c


# --- варианты и типы -------------------------------------------------------
options = {}     # code -> [(id, label)] в порядке формы
single_ui = set()  # radio/list в форме
titles = {}
for f in FF:
    c = f['code']
    if not c:
        continue
    options[c] = [(i, t) for i, t in f['opts']]
    titles[c] = f['label']
    if f['type'] in ('radio', 'list'):
        single_ui.add(c)

# Список без вариантов в HTML (выпадающий): берём варианты из Bitrix24.
BENCH_READY = 'UF_CRM_1714473855'
options[BENCH_READY] = [(str(i['ID']), i['VALUE']) for i in F[BENCH_READY]['items']]
titles[BENCH_READY] = 'Подготовлена ли поверхность СКАМЕЙКА под покраску'
single_ui.add(BENCH_READY)

# Тип контакта (шаг 1) и ответственный менеджер (шаг 2, заполняется сам).
for c in ('UF_CRM_1674045477', 'UF_CRM_1672833451'):
    options[c] = [(str(i['ID']), i['VALUE']) for i in F[c]['items']]
    titles[c] = F[c].get('listLabel') or F[c].get('title')
    single_ui.add(c)

multiple = {c for c in options if F[c]['isMultiple']}

# Квадратура в форме — галочки, но по смыслу это одно значение: в приложении
# выбор одного варианта (в Битрикс24 всё равно уходит списком).
for c, t in titles.items():
    if t.startswith('Квадратура'):
        single_ui.add(c)


def opt_id(c, label):
    for i, t in options[c]:
        if norm(t) == norm(label):
            return i
    raise SystemExit(f'нет варианта {label} в {c} {titles.get(c)}')


# --- своё значение (строки) ------------------------------------------------
strings = {}
for c, f in F.items():
    if f['type'] == 'string':
        strings[c] = (f.get('listLabel') or f.get('formLabel') or f.get('title') or '')


def str_code(pattern):
    hits = [c for c, t in strings.items() if re.search(pattern, t, re.I)]
    if len(hits) != 1:
        raise SystemExit(f'строковое поле {pattern}: {hits}')
    return hits[0]


ROOM_CUSTOM_NAME = {  # подпись помещения → как оно названо в «свое значение (…)»
    'Гостиная': 'Гостиная', 'Детская': 'Детская', 'Кухня': 'Кухня', 'Коридор': 'Коридор',
    'Мокрая зона': 'Мокрая зона', 'Прихожая': 'Прихожая', 'Санузел': 'Санузел',
    'Спальня': 'Спальня', 'Холл': 'Холл', 'Весь дом/квартира': 'Дом', 'Ванная': 'ванная',
}
CUSTOM_PREFIX = {'ceiling': r'^Квадратура потолков[_ ]', 'walls': r'^Квадратура стен свое',
                 'floor': r'^Квадратура пола свое значение'}
STORE_CUSTOM = {'ceiling': r'потолка свое значение склад', 'walls': r'стен склад свое',
                'floor': r'пола свое значение \(Склад\)'}


def room_custom(kind, room):
    if room == 'Склад':
        return str_code(STORE_CUSTOM[kind])
    name = ROOM_CUSTOM_NAME[room]
    return str_code(CUSTOM_PREFIX[kind] + r'.*\(' + re.escape(name) + r'\)$')


SINGLE_CUSTOM = {  # объект → шаблон названия строкового поля
    'windows': r'Квадратура окон свое', 'doors': r'Квадратура дверей свое',
    'stairs': r'Квадратура лестниц свое', 'interior': r'Квадратура предметов интерьера свое',
    'furniture': r'Квадратура мебели и дерева свое', 'facade': r'Квадратура фасада свое',
    'foundation': r'Квадратура фундамента', 'roof': r'Квадратура крыши свое',
    'outdoor_stairs': r'Квадратура наружных лестниц свое', 'pool': r'Квадратура бассейнов свое',
}

# --- объекты ---------------------------------------------------------------
WHERE = code('Где красим')
WHAT = code('Что красим')
OUTSIDE = code('Тип объекта снаружи')

INSIDE_OBJ = [
    # key, подпись в «Что красим», материал, готовность, помещения, квадратура
    ('floor', 'Пол', 'ПОЛ', 'ПОЛА', 'ПОЛ', 'rooms:ПОЛ'),
    ('ceiling', 'Потолок', 'ПОТОЛОК', 'ПОТОЛКА', 'ПОТОЛОК', 'rooms:ПОТОЛОК'),
    ('walls', 'Стены', 'СТЕНЫ', 'СТЕНЫ', 'СТЕНЫ', 'rooms:СТЕНЫ'),
    ('windows', 'Окна', 'ОКНА', 'ОКНА', 'ОКНА', 'ОКНА'),
    ('doors', 'Двери', 'ДВЕРИ', 'ДВЕРИ', 'ДВЕРИ', 'ДВЕРИ'),
    ('stairs', 'Лестница', 'ЛЕСТНИЦА', 'ЛЕСТНИЦЫ', 'ЛЕСТНИЦА', 'ЛЕСТНИЦА'),
    ('interior', 'Предметы интерьера', 'ПРЕДМЕТЫ ИНТЕРЬЕРА', 'ПРЕДМЕТЫ ИНТЕРЬЕРА', None, 'ПРЕДМЕТЫ ИНТЕРЬЕРА'),
    ('furniture', 'Мебель и дерево', 'МЕБЕЛЬ И ДЕРЕВО', 'МЕБЕЛЬ И ДЕРЕВО', None, 'МЕБЕЛЬ И ДЕРЕВО'),
    ('radiators', 'Радиаторы отопления', 'РАДИАТОРЫ ОТОПЛЕНИЯ', 'РАДИАТОРЫ ОТОПЛЕНИЯ', 'РАДИАТОРЫ ОТОПЛЕНИЯ', 'РАДИАТОРЫ ОТОПЛЕНИЯ'),
]
OUTSIDE_OBJ = [
    # key, подпись в «Тип объекта снаружи», материал, готовность, квадратура, особые условия
    ('car', 'Автомашина', 'АВТОМАШИНА', 'АВТОМАШИНА', 'АВТОМАШИНА', None),
    ('pool', 'Бассейн', 'БАССЕЙН', 'БАССЕЙН', 'БАССЕЙН', 'БАССЕЙН'),
    ('facade', 'Фасад', 'ФАСАД', 'ФАСАД', 'ФАСАД', 'ФАСАД ДОМА'),
    ('foundation', 'Фундамент', 'ФУНДАМЕНТ', 'ФУНДАМЕНТ (цоколя)', 'ФУНДАМЕНТ', 'ФУНДАМЕНТ ДОМА'),
    ('roof', 'Крыша', 'КРЫША', 'КРЫША', 'КРЫША', 'КРЫША ДОМА'),
    ('outdoor_stairs', 'Наружная лестница', 'НАРУЖНАЯ ЛЕСТНИЦА', 'НАРУЖНАЯ ЛЕСТНИЦА', 'НАРУЖНАЯ ЛЕСТНИЦА', 'НАРУЖНАЯ ЛЕСТНИЦА'),
    ('fence', 'Забор', 'ЗАБОР', 'ЗАБОР', 'ЗАБОР', None),
    ('swing', 'Качели', 'КАЧЕЛИ', 'КАЧЕЛИ', 'КАЧЕЛИ', None),
    ('bench', 'Скамейка', 'СКАМЕЙКА', None, 'СКАМЕЙКА', None),
    ('structure', 'Конструкция', 'КОНСТРУКЦИЯ', 'КОНСТРУКЦИИ', 'КОНСТРУКЦИЯ', None),
    ('lamps', 'Фонари', 'ФОНАРИ', 'ФОНАРИ', 'ФОНАРИ', None),
    ('kids', 'Детское оборудование', 'ДЕТСКОЕ ОБОРУДОВАНИЕ', 'ДЕТСКОЕ ОБОРУДОВАНИЕ', 'ДЕТСКОЕ ОБОРУДОВАНИЕ', None),
]

objects = []  # dict для Dart
for key, label, mat, rdy, rooms, area in INSIDE_OBJ:
    o = dict(key=key, label=label, group='inside', choiceField=WHAT, choiceId=opt_id(WHAT, label),
             material=code(f'Исходный материал {mat}'),
             readiness=code(f'Подготовлена ли поверхность {rdy} под покраску'),
             rooms=code(f'Помещение {rooms}') if rooms else None,
             roomAreas=[], area=None, areaCustom=None, special=None)
    if area.startswith('rooms:'):
        what = area.split(':')[1]
        for rid, rlabel in options[o['rooms']]:
            ac = code(f'Квадратура {what} {rlabel.upper()}')
            o['roomAreas'].append(dict(room=rlabel, area=ac, custom=room_custom(key, rlabel)))
    else:
        o['area'] = code(f'Квадратура {area}')
        o['areaCustom'] = str_code(SINGLE_CUSTOM[key]) if key in SINGLE_CUSTOM else None
    objects.append(o)
for key, label, mat, rdy, area, special in OUTSIDE_OBJ:
    o = dict(key=key, label=label, group='outside', choiceField=OUTSIDE, choiceId=opt_id(OUTSIDE, label),
             material=code(f'Исходный материал {mat}'),
             readiness=code(f'Подготовлена ли поверхность {rdy} под покраску') if rdy else BENCH_READY,
             rooms=None, roomAreas=[], area=code(f'Квадратура {area}'),
             areaCustom=str_code(SINGLE_CUSTOM[key]) if key in SINGLE_CUSTOM else None,
             special=code(f'Особые условия {special}') if special else None)
    objects.append(o)

PL_ROOMS = code('Помещение ШТУКАТУРИМ')
other = {
    'where': WHERE, 'whereInside': opt_id(WHERE, 'Внутри'), 'whereOutside': opt_id(WHERE, 'Снаружи'),
    'wherePlaster': opt_id(WHERE, 'Штукатурим'), 'whereOrac': opt_id(WHERE, 'ORAC Декор'),
    'whatInside': WHAT, 'outsideType': OUTSIDE,
    'plasterObject': code('Какой объект ШТУКАТУРИМ'),
    'plasterMaterial': code('Материал поверхности ШТУКАТУРИМ'),
    'plasterReady': code('Готовность поверхности к штукатурке (КРАСКИ)'),
    'plasterRooms': PL_ROOMS,
    'plasterDryId': opt_id(PL_ROOMS, 'Сухое помещение'), 'plasterWetId': opt_id(PL_ROOMS, 'Мокрая зона'),
    'plasterDryArea': code('Квадратура сухое помещение ШТУКАТУРИМ'),
    'plasterWetArea': code('Квадратура мокрая зона ШТУКАТУРИМ'),
    'decor': code('Выбор декора'), 'decorReady': code('Готовность к покупке'),
    'gender': code('Пол клиента'), 'age': code('Возраст клиента'), 'psychotype': code('Психотип клиента'),
    'repairStage': code('Стадия ремонта'), 'lighting': code('Освещение в комнатах'),
    'segment': code('Сегмент'), 'coating': code('Тип покрытия'),
    'peopleCount': code('Сколько человек было с клиентом'), 'whoWasWith': code('Кто был с клиентом'),
    'source': code('Источник клиента (КРАСКИ) 2025'), 'sourceOtherId': opt_id(code('Источник клиента (КРАСКИ) 2025'), 'Другое'),
    'sourceText': str_code(r'^Источник клиента \(свое значение\)$'),
    'treats': code('Предпочтения клиента'), 'finalReady': code('Готовность клиента к покупке'),
    'contactType': 'UF_CRM_1674045477', 'responsible': 'UF_CRM_1672833451',
}

# --- 4sell: ключ → наше поле ------------------------------------------------
SPECIAL = {'client_name', 'client_phone', 'client_email', 'client_birthdate', 'client_iin',
           'contact_type', 'lead_title', 'lead_quality_stage'}
ALIAS = {
    'source': 'Источник клиента (КРАСКИ) 2025',
    'paint_area_plastering_wet_zone': 'Квадратура мокрая зона ШТУКАТУРИМ',
    'client_treats': 'Предпочтения клиента',
}
fs_map = {}
for p in P:
    k = p['key']
    if k in SPECIAL:
        continue
    lab = ALIAS.get(k, p['title'])
    c = code(lab)
    fs_map[k] = c
    ours = [t for _, t in options[c]]
    miss = [o for o in p.get('options', []) if norm(o).rstrip('/') not in {norm(x).rstrip('/') for x in ours}]
    if miss:
        raise SystemExit(f'4sell {k}: варианты {miss} не найдены в {c}')

# --- запись ------------------------------------------------------------------
HDR = ('// АВТОМАТИЧЕСКИ СОБРАНО (tools/gen_paint.py) из CRM-формы Битрикс24 №125\n'
       '// «ЛИД-Анкета краски» и crm.lead.fields портала abis.bitrix24.kz (24.12.2026).\n'
       '// Если в Битрикс24 поменяют поля или варианты — файл нужно пересобрать.\n\n')

with open(f'{OUT}/lib/customer/lead_form/paint_form_options.dart', 'w') as w:
    w.write(HDR)
    w.write('class PfOption {\n  const PfOption(this.id, this.label);\n  final String id;\n  final String label;\n}\n\n')
    w.write('/// Варианты полей лида: код → [ID значения списка, подпись] в порядке формы.\n')
    w.write('const Map<String, List<PfOption>> pfOptions = {\n')
    for c in sorted(options):
        items = ', '.join(f'PfOption({dq(i)}, {dq(t)})' for i, t in options[c])
        w.write(f'  {dq(c)}: [{items}], // {titles[c]}\n')
    w.write('};\n\n')
    w.write('/// Поля с одним вариантом (в форме — переключатель или список).\n')
    w.write('const Set<String> pfSingleUi = {\n' + ''.join(f'  {dq(c)},\n' for c in sorted(single_ui)) + '};\n\n')
    w.write('/// Множественные поля в Битрикс24 (значение уходит списком).\n')
    mult_all = sorted(multiple | {c for c, f in F.items() if f['type'] == 'string' and f['isMultiple'] and c in set(
        [o['areaCustom'] for o in objects if o['areaCustom']] + [ra['custom'] for o in objects for ra in o['roomAreas']])})
    w.write('const Set<String> pfB24Multiple = {\n' + ''.join(f'  {dq(c)},\n' for c in mult_all) + '};\n\n')
    w.write('/// Названия полей (для журнала и окон выбора).\n')
    w.write('const Map<String, String> pfTitles = {\n' + ''.join(
        f'  {dq(c)}: {dq(titles[c])},\n' for c in sorted(titles)) + '};\n')


def ds(v):
    return 'null' if v is None else dq(v)


with open(f'{OUT}/lib/customer/lead_form/paint_form_schema.dart', 'w') as w:
    w.write(HDR)
    w.write('/// Квадратура одного помещения (потолок, стены, пол).\n')
    w.write('class PfRoomArea {\n  const PfRoomArea(this.room, this.area, this.custom);\n'
            '  /// Подпись помещения — как вариант в поле «Помещение …» объекта.\n  final String room;\n'
            '  final String area;\n  /// Строковое поле «свое значение» (вариант «Другое»).\n  final String? custom;\n}\n\n')
    w.write('/// Что красим: объект внутри или снаружи и все его поля в лиде.\n')
    w.write('class PfObject {\n  const PfObject({\n    required this.key,\n    required this.label,\n'
            '    required this.inside,\n    required this.choiceField,\n    required this.choiceId,\n'
            '    required this.material,\n    required this.readiness,\n    this.rooms,\n'
            '    this.roomAreas = const [],\n    this.area,\n    this.areaCustom,\n    this.special,\n  });\n'
            '  final String key;\n  final String label;\n  final bool inside;\n'
            '  /// «Что красим» (внутри) или «Тип объекта снаружи» и ID варианта.\n'
            '  final String choiceField;\n  final String choiceId;\n'
            '  final String material;\n  final String readiness;\n  final String? rooms;\n'
            '  /// Квадратура по помещениям (если пусто — одно поле [area]).\n'
            '  final List<PfRoomArea> roomAreas;\n  final String? area;\n  final String? areaCustom;\n'
            '  /// «Особые условия …» (фасад, фундамент, крыша, бассейн, наружная лестница).\n'
            '  final String? special;\n}\n\n')
    w.write('const List<PfObject> pfObjects = [\n')
    for o in objects:
        ra = ''.join(f'PfRoomArea({dq(r["room"])}, {dq(r["area"])}, {ds(r["custom"])}), ' for r in o['roomAreas'])
        w.write(f'  PfObject(key: {dq(o["key"])}, label: {dq(o["label"])}, inside: {"true" if o["group"]=="inside" else "false"}, '
                f'choiceField: {dq(o["choiceField"])}, choiceId: {dq(o["choiceId"])}, material: {dq(o["material"])}, '
                f'readiness: {dq(o["readiness"])}, rooms: {ds(o["rooms"])}, roomAreas: [{ra}], area: {ds(o["area"])}, '
                f'areaCustom: {ds(o["areaCustom"])}, special: {ds(o["special"])}),\n')
    w.write('];\n\n/// Остальные поля лида анкеты.\nclass PfF {\n')
    for k, v in other.items():
        w.write(f'  static const {k} = {dq(v)};\n')
    w.write('}\n')

with open(f'{OUT}/lib/recording/foursell_field_specs.dart', 'w') as w:
    w.write('// АВТОМАТИЧЕСКИ СОБРАНО (tools/gen_paint.py) из paint-fields.json 4sell\n'
            '// (ABIS-Mobile-API-1.1, questionnaire kraski-demo-v1): 82 поля анкеты,\n'
            '// типы и допустимые варианты. Значения, которых нет в options, 4sell\n'
            '// отклоняет (422 invalid_field) — приложение такие значения не отправляет.\n\n')
    w.write('class FsFieldSpec {\n  const FsFieldSpec(this.key, this.title, this.type, this.options);\n'
            '  final String key;\n  final String title;\n  /// radio | checkbox | text | tel | email | date\n'
            '  final String type;\n  final List<String> options;\n}\n\n')
    w.write("const String fsDirection = 'paint';\nconst String fsQuestionnaireVersion = 'kraski-demo-v1';\n\n")
    w.write('const List<FsFieldSpec> fsFieldSpecs = [\n')
    for p in P:
        opts = ', '.join(dq(o) for o in p.get('options', []))
        w.write(f'  FsFieldSpec({dq(p["key"])}, {dq(p["title"])}, {dq(p["type"])}, [{opts}]),\n')
    w.write('];\n\nfinal Map<String, FsFieldSpec> fsFieldByKey = {for (final f in fsFieldSpecs) f.key: f};\n')

with open(f'{OUT}/lib/recording/foursell_keys.dart', 'w') as w:
    w.write('// АВТОМАТИЧЕСКИ СОБРАНО (tools/gen_paint.py): ключ 4sell → поле лида\n'
            '// Битрикс24 из анкеты «Красок». Поля без пары (имя, телефон, e-mail, дата\n'
            '// рождения, ИИН, тип контакта, название лида, стадия) — в foursell_fields.dart.\n\n')
    w.write('const Map<String, String> fsKeyToField = {\n')
    for k, c in fs_map.items():
        w.write(f'  {dq(k)}: {dq(c)}, // {titles[c]}\n')
    w.write('};\n')

print('objects', len(objects), 'options', len(options), 'fs_map', len(fs_map), 'special', len(SPECIAL))
