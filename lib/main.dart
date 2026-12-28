import 'package:flutter/material.dart';
import 'package:centrkrasok/router/router.dart';
import 'package:centrkrasok/theme/theme.dart';
import 'package:centrkrasok/repositories/products/local_db.dart';
import 'package:centrkrasok/catalog/compare/compare_store.dart';
import 'package:centrkrasok/customer/bad_lead_queue.dart';
import 'package:centrkrasok/cart/cart_local_store.dart';
import 'package:centrkrasok/recording/recording_upload_queue.dart';
import 'package:centrkrasok/common/call_recording_service.dart';
import 'package:centrkrasok/recording/recording_stage_aware.dart';
import 'package:centrkrasok/recording/assist_overlay.dart';
import 'package:centrkrasok/recording/diag_log.dart';
import 'package:centrkrasok/recording/consultation_results.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Инициализируем локальную БД (офлайн-кэш каталога)
  await LocalDb.init();

  // Инициализируем хранилище сравнения
  await CompareStore.instance.init();

  // Примечание: SyncService (фоновая отправка офлайн-очереди корзин/заказов)
  // пока не подключаем — корзины в centrkrasok ещё нет.

  // Некачественные лиды, не доехавшие до Bitrix в прошлый запуск.
  BadLeadQueue.instance.restore();

  // Неотправленное в 4sell с прошлого запуска; затем закрываем
  // консультацию, если приложение закрыли посреди записи.
  // Журнал совместного теста 4sell — Меню → «Диагностика 4sell».
  DiagLog.instance.load().then((_) => ConsultationResults.instance.loadFinals());
  RecordingUploadQueue.instance.restore().then(
      (_) => CallRecordingService.instance.recoverInterruptedSession());

  // Значок количества товаров у корзины в нижнем меню.
  CartBadge.refresh();

  runApp(MaterialApp(
    theme: darkTheme,
    initialRoute: '/',
    routes: routes,
    // Этап консультации при возврате на экран кнопкой «Назад».
    navigatorObservers: [recordingRouteObserver],
    navigatorKey: appNavigatorKey,
    // Кнопка подсказок 4sell поверх всех экранов, пока идёт запись.
    builder: (context, child) => FsAssistHost(child: child),
  ));
}
