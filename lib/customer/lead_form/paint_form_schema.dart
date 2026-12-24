// АВТОМАТИЧЕСКИ СОБРАНО (tools/gen_paint.py) из CRM-формы Битрикс24 №125
// «ЛИД-Анкета краски» и crm.lead.fields портала abis.bitrix24.kz (24.12.2026).
// Если в Битрикс24 поменяют поля или варианты — файл нужно пересобрать.

/// Квадратура одного помещения (потолок, стены, пол).
class PfRoomArea {
  const PfRoomArea(this.room, this.area, this.custom);
  /// Подпись помещения — как вариант в поле «Помещение …» объекта.
  final String room;
  final String area;
  /// Строковое поле «свое значение» (вариант «Другое»).
  final String? custom;
}

/// Что красим: объект внутри или снаружи и все его поля в лиде.
class PfObject {
  const PfObject({
    required this.key,
    required this.label,
    required this.inside,
    required this.choiceField,
    required this.choiceId,
    required this.material,
    required this.readiness,
    this.rooms,
    this.roomAreas = const [],
    this.area,
    this.areaCustom,
    this.special,
  });
  final String key;
  final String label;
  final bool inside;
  /// «Что красим» (внутри) или «Тип объекта снаружи» и ID варианта.
  final String choiceField;
  final String choiceId;
  final String material;
  final String readiness;
  final String? rooms;
  /// Квадратура по помещениям (если пусто — одно поле [area]).
  final List<PfRoomArea> roomAreas;
  final String? area;
  final String? areaCustom;
  /// «Особые условия …» (фасад, фундамент, крыша, бассейн, наружная лестница).
  final String? special;
}

const List<PfObject> pfObjects = [
  PfObject(key: 'floor', label: 'Пол', inside: true, choiceField: 'UF_CRM_1672922510', choiceId: '29823', material: 'UF_CRM_1672818973', readiness: 'UF_CRM_1674215383', rooms: 'UF_CRM_1673003938', roomAreas: [PfRoomArea('Гостиная', 'UF_CRM_1713880187', 'UF_CRM_1713934857'), PfRoomArea('Детская', 'UF_CRM_1713880260', 'UF_CRM_1713934892'), PfRoomArea('Кухня', 'UF_CRM_1713880321', 'UF_CRM_1713934917'), PfRoomArea('Коридор', 'UF_CRM_1713880367', 'UF_CRM_1713934941'), PfRoomArea('Мокрая зона', 'UF_CRM_1713880414', 'UF_CRM_1713935255'), PfRoomArea('Прихожая', 'UF_CRM_1713880462', 'UF_CRM_1713935688'), PfRoomArea('Санузел', 'UF_CRM_1713880522', 'UF_CRM_1713936089'), PfRoomArea('Спальня', 'UF_CRM_1713880117', 'UF_CRM_1713936110'), PfRoomArea('Холл', 'UF_CRM_1713880642', 'UF_CRM_1713936149'), PfRoomArea('Весь дом/квартира', 'UF_CRM_1713880688', 'UF_CRM_1713934824'), PfRoomArea('Ванная', 'UF_CRM_1713880721', 'UF_CRM_1713936170'), PfRoomArea('Склад', 'UF_CRM_1713880762', 'UF_CRM_1713936194'), ], area: null, areaCustom: null, special: null),
  PfObject(key: 'ceiling', label: 'Потолок', inside: true, choiceField: 'UF_CRM_1672922510', choiceId: '29825', material: 'UF_CRM_1672909904', readiness: 'UF_CRM_1672894227', rooms: 'UF_CRM_1673004169', roomAreas: [PfRoomArea('Гостиная', 'UF_CRM_1672999774', 'UF_CRM_1713785535'), PfRoomArea('Детская', 'UF_CRM_1713509558', 'UF_CRM_1713785558'), PfRoomArea('Кухня', 'UF_CRM_1713509646', 'UF_CRM_1713785581'), PfRoomArea('Коридор', 'UF_CRM_1713529952', 'UF_CRM_1713785599'), PfRoomArea('Мокрая зона', 'UF_CRM_1713509724', 'UF_CRM_1713785626'), PfRoomArea('Прихожая', 'UF_CRM_1713510078', 'UF_CRM_1713785646'), PfRoomArea('Санузел', 'UF_CRM_1713510153', 'UF_CRM_1713785661'), PfRoomArea('Спальня', 'UF_CRM_1713510220', 'UF_CRM_1713785505'), PfRoomArea('Холл', 'UF_CRM_1713510361', 'UF_CRM_1713785679'), PfRoomArea('Весь дом/квартира', 'UF_CRM_1713510691', 'UF_CRM_1713785454'), PfRoomArea('Ванная', 'UF_CRM_1713852860', 'UF_CRM_1713785729'), PfRoomArea('Склад', 'UF_CRM_1713875682', 'UF_CRM_1674188628'), ], area: null, areaCustom: null, special: null),
  PfObject(key: 'walls', label: 'Стены', inside: true, choiceField: 'UF_CRM_1672922510', choiceId: '29827', material: 'UF_CRM_1672909984', readiness: 'UF_CRM_1674215443', rooms: 'UF_CRM_1673004121', roomAreas: [PfRoomArea('Гостиная', 'UF_CRM_1713526158', 'UF_CRM_1713785818'), PfRoomArea('Детская', 'UF_CRM_1713526215', 'UF_CRM_1713785841'), PfRoomArea('Коридор', 'UF_CRM_1713526316', 'UF_CRM_1713785880'), PfRoomArea('Кухня', 'UF_CRM_1713526270', 'UF_CRM_1713785863'), PfRoomArea('Мокрая зона', 'UF_CRM_1713526370', 'UF_CRM_1713785903'), PfRoomArea('Прихожая', 'UF_CRM_1713526458', 'UF_CRM_1713785936'), PfRoomArea('Санузел', 'UF_CRM_1713526515', 'UF_CRM_1713785968'), PfRoomArea('Спальня', 'UF_CRM_1713510848', 'UF_CRM_1713785998'), PfRoomArea('Холл', 'UF_CRM_1713526564', 'UF_CRM_1713786021'), PfRoomArea('Весь дом/квартира', 'UF_CRM_1713526780', 'UF_CRM_1713785792'), PfRoomArea('Ванная', 'UF_CRM_1672999888', 'UF_CRM_1713786047'), PfRoomArea('Склад', 'UF_CRM_1713875630', 'UF_CRM_1674195768'), ], area: null, areaCustom: null, special: null),
  PfObject(key: 'windows', label: 'Окна', inside: true, choiceField: 'UF_CRM_1672922510', choiceId: '29829', material: 'UF_CRM_1672910065', readiness: 'UF_CRM_1674215487', rooms: 'UF_CRM_1673004655', roomAreas: [], area: 'UF_CRM_1672999929', areaCustom: 'UF_CRM_1674195788', special: null),
  PfObject(key: 'doors', label: 'Двери', inside: true, choiceField: 'UF_CRM_1672922510', choiceId: '29831', material: 'UF_CRM_1672910104', readiness: 'UF_CRM_1674215575', rooms: 'UF_CRM_1673004918', roomAreas: [], area: 'UF_CRM_1673000033', areaCustom: 'UF_CRM_1674195805', special: null),
  PfObject(key: 'stairs', label: 'Лестница', inside: true, choiceField: 'UF_CRM_1672922510', choiceId: '29833', material: 'UF_CRM_1672910155', readiness: 'UF_CRM_1674215618', rooms: 'UF_CRM_1673004975', roomAreas: [], area: 'UF_CRM_1673000126', areaCustom: 'UF_CRM_1674195839', special: null),
  PfObject(key: 'interior', label: 'Предметы интерьера', inside: true, choiceField: 'UF_CRM_1672922510', choiceId: '29835', material: 'UF_CRM_1672910018', readiness: 'UF_CRM_1674215686', rooms: null, roomAreas: [], area: 'UF_CRM_1673000274', areaCustom: 'UF_CRM_1674195863', special: null),
  PfObject(key: 'furniture', label: 'Мебель и дерево', inside: true, choiceField: 'UF_CRM_1672922510', choiceId: '29837', material: 'UF_CRM_1672909936', readiness: 'UF_CRM_1674217901', rooms: null, roomAreas: [], area: 'UF_CRM_1673000620', areaCustom: 'UF_CRM_1674195883', special: null),
  PfObject(key: 'radiators', label: 'Радиаторы отопления', inside: true, choiceField: 'UF_CRM_1672922510', choiceId: '76193', material: 'UF_CRM_1721383120', readiness: 'UF_CRM_1721390412', rooms: 'UF_CRM_1721385091', roomAreas: [], area: 'UF_CRM_1721384559', areaCustom: null, special: null),
  PfObject(key: 'car', label: 'Автомашина', inside: false, choiceField: 'UF_CRM_1672898208', choiceId: '49387', material: 'UF_CRM_1714472366', readiness: 'UF_CRM_1714473924', rooms: null, roomAreas: [], area: 'UF_CRM_1714475531', areaCustom: null, special: null),
  PfObject(key: 'pool', label: 'Бассейн', inside: false, choiceField: 'UF_CRM_1672898208', choiceId: '28739', material: 'UF_CRM_1673259613', readiness: 'UF_CRM_1674218181', rooms: null, roomAreas: [], area: 'UF_CRM_1673256288', areaCustom: 'UF_CRM_1674195991', special: 'UF_CRM_1673339640'),
  PfObject(key: 'facade', label: 'Фасад', inside: false, choiceField: 'UF_CRM_1672898208', choiceId: '28735', material: 'UF_CRM_1673005784', readiness: 'UF_CRM_1674217968', rooms: null, roomAreas: [], area: 'UF_CRM_1673009614', areaCustom: 'UF_CRM_1674195904', special: 'UF_CRM_1673339139'),
  PfObject(key: 'foundation', label: 'Фундамент', inside: false, choiceField: 'UF_CRM_1672898208', choiceId: '28737', material: 'UF_CRM_1673257665', readiness: 'UF_CRM_1674218017', rooms: null, roomAreas: [], area: 'UF_CRM_1673009663', areaCustom: 'UF_CRM_1674195935', special: 'UF_CRM_1673339425'),
  PfObject(key: 'roof', label: 'Крыша', inside: false, choiceField: 'UF_CRM_1672898208', choiceId: '31139', material: 'UF_CRM_1673257803', readiness: 'UF_CRM_1674218062', rooms: null, roomAreas: [], area: 'UF_CRM_1673009700', areaCustom: 'UF_CRM_1674195953', special: 'UF_CRM_1673339571'),
  PfObject(key: 'outdoor_stairs', label: 'Наружная лестница', inside: false, choiceField: 'UF_CRM_1672898208', choiceId: '31223', material: 'UF_CRM_1673259743', readiness: 'UF_CRM_1674218126', rooms: null, roomAreas: [], area: 'UF_CRM_1673009782', areaCustom: 'UF_CRM_1674195975', special: 'UF_CRM_1673339798'),
  PfObject(key: 'fence', label: 'Забор', inside: false, choiceField: 'UF_CRM_1672898208', choiceId: '49391', material: 'UF_CRM_1714472518', readiness: 'UF_CRM_1714474012', rooms: null, roomAreas: [], area: 'UF_CRM_1714475596', areaCustom: null, special: null),
  PfObject(key: 'swing', label: 'Качели', inside: false, choiceField: 'UF_CRM_1672898208', choiceId: '49393', material: 'UF_CRM_1714472681', readiness: 'UF_CRM_1714484487', rooms: null, roomAreas: [], area: 'UF_CRM_1714475695', areaCustom: null, special: null),
  PfObject(key: 'bench', label: 'Скамейка', inside: false, choiceField: 'UF_CRM_1672898208', choiceId: '49395', material: 'UF_CRM_1714472167', readiness: 'UF_CRM_1714473855', rooms: null, roomAreas: [], area: 'UF_CRM_1714474980', areaCustom: null, special: null),
  PfObject(key: 'structure', label: 'Конструкция', inside: false, choiceField: 'UF_CRM_1672898208', choiceId: '49477', material: 'UF_CRM_1714472822', readiness: 'UF_CRM_1714474139', rooms: null, roomAreas: [], area: 'UF_CRM_1714475798', areaCustom: null, special: null),
  PfObject(key: 'lamps', label: 'Фонари', inside: false, choiceField: 'UF_CRM_1672898208', choiceId: '49401', material: 'UF_CRM_1714472945', readiness: 'UF_CRM_1714474227', rooms: null, roomAreas: [], area: 'UF_CRM_1714476329', areaCustom: null, special: null),
  PfObject(key: 'kids', label: 'Детское оборудование', inside: false, choiceField: 'UF_CRM_1672898208', choiceId: '49403', material: 'UF_CRM_1714473051', readiness: 'UF_CRM_1714474295', rooms: null, roomAreas: [], area: 'UF_CRM_1714476450', areaCustom: null, special: null),
];

/// Остальные поля лида анкеты.
class PfF {
  static const where = 'UF_CRM_1672895662';
  static const whereInside = '28583';
  static const whereOutside = '28585';
  static const wherePlaster = '72171';
  static const whereOrac = '100551';
  static const whatInside = 'UF_CRM_1672922510';
  static const outsideType = 'UF_CRM_1672898208';
  static const plasterObject = 'UF_CRM_1716446476';
  static const plasterMaterial = 'UF_CRM_1716466659';
  static const plasterReady = 'UF_CRM_1716472256';
  static const plasterRooms = 'UF_CRM_1716467534';
  static const plasterDryId = '72291';
  static const plasterWetId = '72293';
  static const plasterDryArea = 'UF_CRM_1716467320';
  static const plasterWetArea = 'UF_CRM_1716468467';
  static const decor = 'UF_CRM_1769600840';
  static const decorReady = 'UF_CRM_1769603331';
  static const gender = 'UF_CRM_1674041857';
  static const age = 'UF_CRM_1674042899';
  static const psychotype = 'UF_CRM_1674046363';
  static const repairStage = 'UF_CRM_1636541019';
  static const lighting = 'UF_CRM_1672895244';
  static const segment = 'UF_CRM_1719468998';
  static const coating = 'UF_CRM_1721118453';
  static const peopleCount = 'UF_CRM_1636358700';
  static const whoWasWith = 'UF_CRM_1636547473';
  static const source = 'UF_CRM_1674124214';
  static const sourceOtherId = '35555';
  static const sourceText = 'UF_CRM_1636538599';
  static const treats = 'UF_CRM_1698862069';
  static const finalReady = 'UF_CRM_1740055561';
  static const contactType = 'UF_CRM_1674045477';
  static const responsible = 'UF_CRM_1672833451';
}
