import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kidsmonnter/main.dart';

void main() {
  testWidgets(
      'caregiver sees checked setup steps, then refreshes the status on a narrow Arabic screen',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    const channel = MethodChannel('kidsmonnter/control');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    var adminActive = false;
    final calls = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      if (call.method == 'getStatus') {
        return <String, Object>{
          'enabled': false,
          'overlayAllowed': true,
          'exactAlarmAllowed': true,
          'batteryOptimizationIgnored': false,
          'uninstallGuardEnabled': false,
          'dailyMinutes': 10,
        };
      }
      if (call.method == 'getDevicePolicyStatus') {
        return <String, Object>{
          'adminActive': adminActive,
          'deviceOwner': false
        };
      }
      if (call.method == 'activateDeviceAdministrator') {
        adminActive = true;
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await tester.pumpWidget(const KidsMonnterApp());
    await tester.pumpAndSettle();
    expect(find.text('إكمال إعداد الحماية'), findsOneWidget);
    expect(find.text('الصلاحيات المستوفاة: 2 من 5'), findsOneWidget);
    expect(find.text('منع الحذف على مستوى النظام يتطلب وضع «مالك الجهاز».'),
        findsOneWidget);
    final scrollable = find.byType(Scrollable);
    final admin = find.widgetWithText(FilledButton, 'تفعيل مسؤول الجهاز');
    await tester.scrollUntilVisible(admin, 180, scrollable: scrollable);
    await tester.ensureVisible(admin);
    await tester.pumpAndSettle();
    await tester.tap(admin.hitTestable());
    await tester.pumpAndSettle();
    expect(
        calls.where((c) => c == 'activateDeviceAdministrator'), hasLength(1));
    expect(calls, isNot(contains('startProtection')));
    final refresh = find.widgetWithText(FilledButton, 'تحقق من الصلاحيات');
    await tester.scrollUntilVisible(refresh, 200,
        scrollable: scrollable, maxScrolls: 30);
    await tester.ensureVisible(refresh);
    await tester.pumpAndSettle();
    await tester.tap(refresh.hitTestable());
    await tester.pumpAndSettle();
    await tester.dragUntilVisible(find.text('إكمال إعداد الحماية'),
        find.byType(ListView), const Offset(0, 400),
        maxIteration: 25);
    await tester.pumpAndSettle();
    expect(find.text('الصلاحيات المستوفاة: 3 من 5'), findsOneWidget);
    expect(find.byType(Switch), findsNothing);
    expect(calls, isNot(contains('startProtection')));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
