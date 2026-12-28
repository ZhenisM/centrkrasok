import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:centrkrasok/recording/assist_overlay.dart';
import 'package:centrkrasok/recording/consultation_results.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
      const MethodChannel('com.llfbandit.record/messages'), (_) async => null);

  testWidgets('отмена выбора показывается как «Убрать выбор: …»', (tester) async {
    final r = ConsultationResults.instance;
    r.proposals.value = [
      FsProposal(
          field: 'inside_paint_items', proposalId: 'p1', value: null, oldValue: const ['Стены'],
          baseVersion: 2, disposition: 'needs_confirmation', hidden: false),
    ];
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: SingleChildScrollView(child: FsAssistPanel()))));
    expect(find.text('Убрать выбор: Стены'), findsOneWidget);
    expect(find.text('Поле станет пустым'), findsOneWidget);
    expect(find.text('Принять'), findsOneWidget);
    expect(find.text('—'), findsNothing);
    r.proposals.value = const [];
  });
}
