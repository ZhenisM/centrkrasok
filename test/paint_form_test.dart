import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:centrkrasok/customer/lead_form/paint_form_model.dart';
import 'package:centrkrasok/customer/lead_form/paint_form_options.dart';
import 'package:centrkrasok/customer/lead_form/paint_form_schema.dart';
import 'package:centrkrasok/customer/lead_form/paint_form_section.dart';
import 'package:centrkrasok/recording/foursell_field_specs.dart';
import 'package:centrkrasok/recording/foursell_fields.dart';
import 'package:centrkrasok/recording/foursell_keys.dart';

PfObject obj(String key) => pfObjects.firstWhere((o) => o.key == key);

String id(String field, String label) => pfOptionId(field, label)!;

FsExtra extra({bool designer = false, bool chosen = true}) =>
    FsExtra(name: 'Иван', phone: '+77001234567', designer: designer, designerChosen: chosen);

void main() {
  group('справочники', () {
    test('у каждого поля анкеты есть варианты или это текст', () {
      for (final f in pfConds.keys) {
        expect(pfTextFields.contains(f) || pfOptionsOf(f).isNotEmpty, isTrue, reason: f);
      }
    });

    test('все 82 поля 4sell привязаны, варианты 4sell есть у нас', () {
      expect(fsFieldSpecs.length, 82);
      final snap = fsSnapshot(PaintFormData(), extra());
      expect(snap.keys.toSet(), fsFieldSpecs.map((f) => f.key).toSet());
      for (final e in fsKeyToField.entries) {
        final spec = fsFieldByKey[e.key]!;
        for (final o in spec.options) {
          final d = PaintFormData();
          expect(fsApply(d, extra(), e.key, spec.type == 'checkbox' ? [o] : o, reveal: true), isTrue,
              reason: '${e.key}: $o');
        }
      }
    });
  });

  group('ветки анкеты', () {
    test('квадратура потолка в гостиной видна только по цепочке выбора', () {
      final d = PaintFormData();
      final ceiling = obj('ceiling');
      final living = ceiling.roomAreas.firstWhere((r) => r.room == 'Гостиная');
      expect(d.visible(living.area), isFalse);
      d.tap(PfF.where, PfF.whereInside);
      d.tap(PfF.whatInside, ceiling.choiceId);
      expect(d.visible(ceiling.material), isTrue);
      expect(d.visible(living.area), isFalse);
      d.tap(ceiling.rooms!, id(ceiling.rooms!, 'Гостиная'));
      expect(d.visible(living.area), isTrue);
      expect(d.visible(living.custom!), isFalse);
      d.tap(living.area, pfOtherId(living.area)!);
      expect(d.visible(living.custom!), isTrue);
    });

    test('одиночное поле заменяет выбор, множественное копит', () {
      final d = PaintFormData();
      d.tap(PfF.age, id(PfF.age, '25-35 лет'));
      d.tap(PfF.age, id(PfF.age, '35-45 лет'));
      expect(d.selected(PfF.age), {id(PfF.age, '35-45 лет')});
      d.tap(PfF.where, PfF.whereInside);
      d.tap(PfF.where, PfF.whereOutside);
      expect(d.selected(PfF.where).length, 2);
    });

    test('скрытая ветка не уходит в лид, но выбор сохраняется', () {
      final d = PaintFormData();
      final walls = obj('walls');
      d.tap(PfF.where, PfF.whereInside);
      d.tap(PfF.whatInside, walls.choiceId);
      d.tap(walls.material, id(walls.material, 'Бетон'));
      expect(d.leadFields()[walls.material], [id(walls.material, 'Бетон')]);
      d.tap(PfF.where, PfF.whereInside); // сняли «Внутри»
      expect(d.leadFields().containsKey(walls.material), isFalse);
      expect(d.selected(walls.material), isNotEmpty);
    });
  });

  group('поля лида', () {
    test('множественные — списком, одиночные — значением, своё значение — текстом', () {
      final d = PaintFormData();
      final ceiling = obj('ceiling');
      final kitchen = ceiling.roomAreas.firstWhere((r) => r.room == 'Кухня');
      d
        ..tap(PfF.gender, id(PfF.gender, 'Женщина'))
        ..tap(PfF.repairStage, id(PfF.repairStage, 'Проект'))
        ..tap(PfF.where, PfF.whereInside)
        ..tap(PfF.whatInside, ceiling.choiceId)
        ..tap(ceiling.rooms!, id(ceiling.rooms!, 'Кухня'))
        ..tap(kitchen.area, pfOtherId(kitchen.area)!)
        ..setText(kitchen.custom!, '17,5');
      final f = d.leadFields();
      expect(f[PfF.repairStage], id(PfF.repairStage, 'Проект')); // одиночное в Битрикс24
      expect(f[PfF.where], [PfF.whereInside]);
      expect(f[kitchen.area], [pfOtherId(kitchen.area)]);
      expect(f[kitchen.custom!], ['17,5']);
      // Общее поле «Пол клиента» тоже заполняется.
      expect(f['UF_CRM_1636347555'], '13557');
    });

    test('обязательные поля как на сайте', () {
      final d = PaintFormData();
      expect(d.validate(), isNotNull);
      d
        ..tap(PfF.gender, id(PfF.gender, 'Мужчина'))
        ..tap(PfF.age, id(PfF.age, '45-55 лет'))
        ..tap(PfF.psychotype, id(PfF.psychotype, 'Визуал'));
      expect(d.validate(), isNull);
      d.iin = '123';
      expect(d.validate(), 'ИИН — 12 цифр');
    });

    test('ответственный менеджер находится по ФИО в любом порядке', () {
      final o = pfOptionsOf(PfF.responsible).firstWhere((o) => o.label.split(' ').length == 2);
      final parts = o.label.split(' ');
      expect(pfResponsibleId('${parts[1]} ${parts[0]}'), o.id);
      expect(pfResponsibleId('Несуществующий Менеджер'), isNull);
    });
  });

  group('4sell', () {
    test('подписи сводятся к вариантам 4sell (МДФ/ДСП/ДВП, тип контакта)', () {
      final d = PaintFormData();
      final ceiling = obj('ceiling');
      d
        ..tap(PfF.where, PfF.whereInside)
        ..tap(PfF.whatInside, ceiling.choiceId)
        ..tap(ceiling.material, id(ceiling.material, 'МДФ/ДСП/ДВП'));
      final snap = fsSnapshot(d, extra());
      expect(snap['source_material_ceiling'], ['МДФ/ДСП/ДВП/']);
      expect(snap['contact_type'], 'Клиенты');
      expect(fsSnapshot(d, extra(designer: true))['contact_type'], 'Дизайнер');
      // Тип по умолчанию, не выбранный менеджером, в 4sell не уходит.
      expect(fsSnapshot(d, extra(chosen: false))['contact_type'], isNull);
    });

    test('скрытое поле в снимке — null', () {
      final d = PaintFormData();
      final walls = obj('walls');
      d
        ..tap(PfF.where, PfF.whereInside)
        ..tap(PfF.whatInside, walls.choiceId)
        ..tap(walls.material, id(walls.material, 'Бетон'));
      expect(fsSnapshot(d, extra())['source_material_walls'], ['Бетон']);
      d.tap(PfF.whatInside, walls.choiceId);
      expect(fsSnapshot(d, extra())['source_material_walls'], isNull);
    });

    test('принятое предложение раскрывает ветку (reveal)', () {
      final d = PaintFormData();
      final walls = obj('walls');
      final living = walls.roomAreas.firstWhere((r) => r.room == 'Гостиная');
      expect(fsIsVisible(d, 'paint_area_walls_living_room'), isFalse);
      expect(fsApply(d, extra(), 'paint_area_walls_living_room', ['20 кв.м'], reveal: true), isTrue);
      expect(d.visible(living.area), isTrue);
      expect(d.selected(living.area), {id(living.area, '20 кв.м')});
      expect(d.isSelected(PfF.where, PfF.whereInside), isTrue);
    });

    test('у 4sell один вариант, у нас отмечено два — не отправляется', () {
      final d = PaintFormData();
      d
        ..tap(PfF.where, PfF.wherePlaster)
        ..tap(PfF.plasterRooms, PfF.plasterDryId)
        ..tap(PfF.plasterRooms, PfF.plasterWetId);
      expect(fsSnapshot(d, extra())['paint_room_plastering'], isA<FsUnrepresentable>());
      d.tap(PfF.plasterRooms, PfF.plasterDryId);
      expect(fsSnapshot(d, extra())['paint_room_plastering'], 'Мокрая зона');
    });

    test('дата рождения и стадия лида', () {
      final d = PaintFormData();
      expect(fsApply(d, extra(), 'client_birthdate', '1990-05-17'), isTrue);
      expect(d.birthDateIso, '1990-05-17');
      expect(fsApply(d, extra(), 'client_birthdate', '17.05.1990'), isFalse);
      expect(fsApply(d, extra(), 'lead_quality_stage', 'Качественный лид'), isFalse);
    });
  });

  testWidgets('анкета раскрывает блок объекта по выбору', (tester) async {
    final d = PaintFormData();
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: PaintFormSection(data: d))),
    ));
    expect(find.text('Что красим внутри'), findsNothing);
    await tester.tap(find.text('Внутри'));
    await tester.pump();
    expect(find.text('Что красим внутри'), findsOneWidget);
    await tester.ensureVisible(find.text('Потолок'));
    await tester.tap(find.text('Потолок'));
    await tester.pump();
    expect(find.text('Исходный материал'), findsOneWidget);
    expect(find.text('Подготовлена ли поверхность'), findsOneWidget);
    expect(pfOptions.isNotEmpty, isTrue);
  });
}
