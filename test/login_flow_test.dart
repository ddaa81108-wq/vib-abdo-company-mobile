import 'package:flutter/material.dart';
import 'package:flutter_api_layer/api_layer.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:vib_abdo_company_mobile/features/home/home_dashboard.dart';
import 'package:vib_abdo_company_mobile/features/home/home_shell.dart';
import 'package:vib_abdo_company_mobile/features/login/login_screen.dart';
import 'package:vib_abdo_company_mobile/notifications/unread_badge.dart';
import 'package:vib_abdo_company_mobile/ui/strings.dart';

import 'package:vib_abdo_company_mobile/state/theme_controller.dart';

import 'support/pump_app.dart';

void main() {
  testWidgets(
    'a changed username and full password survive network loss while typing',
    (tester) async {
      await pumpFakeApp(tester);
      final username = find.byKey(LoginScreen.usernameKey);
      final password = find.byKey(LoginScreen.passwordKey);
      await tester.enterText(username, 'admin.demo');
      await tester.enterText(username, 'another.account@example.test');
      await tester.showKeyboard(password);
      tester.testTextInput.enterText('LongPass');
      await tester.pump();
      final passwordField = find.descendant(
        of: password,
        matching: find.byType(EditableText),
      );
      final edit = tester.widget<EditableText>(passwordField);
      final online = ProviderScope.containerOf(tester.element(password))
          .read(onlineProvider.notifier);
      expect(edit.focusNode.hasFocus, isTrue);
      online.setOnline(false);
      await tester.pump();
      expect(edit.focusNode.hasFocus, isTrue);
      expect(tester.widget<TextField>(password).enabled, isTrue);
      const fullPassword = 'LongPassword!123456789';
      for (var length = 1; length <= fullPassword.length; length++) {
        final prefix = fullPassword.substring(0, length);
        tester.testTextInput.enterText(prefix);
        await tester.pump();
        expect(edit.focusNode.hasFocus, isTrue, reason: 'character $length');
        expect(edit.controller.text, prefix);
      }
      expect(edit.controller.text, 'LongPassword!123456789');
      expect(
        tester
            .widget<FilledButton>(find.byKey(LoginScreen.submitKey))
            .onPressed,
        isNull,
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(find.byKey(LoginScreen.errorKey), findsNothing);
      online.setOnline(true);
      await tester.pump();
      expect(edit.controller.text, 'LongPassword!123456789');
      expect(
        tester.widget<TextField>(username).controller?.text,
        'another.account@example.test',
      );
      expect(
        tester
            .widget<FilledButton>(find.byKey(LoginScreen.submitKey))
            .onPressed,
        isNotNull,
      );
    },
  );

  testWidgets(
    'employee sees only server-granted sections and the server unread count',
    (tester) async {
      await pumpFakeApp(tester);
      expect(find.byKey(LoginScreen.submitKey), findsOneWidget);

      await signIn(tester, username: 'employee.demo', password: 'demo-only');

      expect(find.byKey(HomeShell.shellKey), findsOneWidget);
      expect(find.text('موظف استلام تجريبي'), findsOneWidget);
      expect(find.text(AppStrings.roleEmployee), findsOneWidget);
      expect(
        find.byKey(HomeShell.sectionKey(SectionKey.collections)),
        findsOneWidget,
      );
      expect(homeWritable(tester), contains(SectionKey.collections));
      expect(
        find.byKey(HomeShell.sectionKey(SectionKey.customers)),
        findsNothing,
      );
      expect(homeWritable(tester), isNot(contains(SectionKey.customers)));
      expect(
        find.byKey(HomeShell.sectionKey(SectionKey.treasury)),
        findsNothing,
      );
      expect(
        find.byKey(HomeShell.sectionKey(SectionKey.reports)),
        findsNothing,
      );
      expect(homeWritable(tester), contains(SectionKey.collections));
      final badge = tester.widget<Text>(find.byKey(UnreadBadge.badgeKey));
      expect(badge.data, '1');
      // Home is the icon grid only: no date and no amounts.
      expect(find.text('2026-10-19'), findsNothing);
      expect(find.textContaining('د.ل'), findsNothing);
      expect(find.textContaining('ج.م'), findsNothing);
      // An employee cannot open settings, so there is no settings tile.
      expect(find.byKey(HomeDashboard.settingsTileKey), findsNothing);

      await tester.tap(find.byKey(HomeShell.logoutKey));
      await tester.pumpAndSettle(
        const Duration(milliseconds: 50),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 20),
      );
      expect(find.text(AppStrings.logoutConfirm), findsOneWidget);
      await tester.tap(find.byKey(const Key('logout-confirm')));
      await tester.pumpAndSettle(
        const Duration(milliseconds: 50),
        EnginePhase.sendSemanticsUpdate,
        const Duration(seconds: 20),
      );
      expect(find.byKey(LoginScreen.submitKey), findsOneWidget);
    },
  );

  testWidgets(
    'admin with no permission list sees the sections the flag opens',
    (tester) async {
      await pumpFakeApp(tester);
      await signIn(tester, username: 'admin.demo', password: 'demo-only');

      expect(find.text('مدير تجريبي'), findsOneWidget);
      expect(find.text(AppStrings.roleAdmin), findsOneWidget);
      expect(
        find.byKey(HomeShell.sectionKey(SectionKey.treasury)),
        findsOneWidget,
      );
      expect(homeWritable(tester), contains(SectionKey.treasury));
      expect(find.byKey(HomeShell.writeKey(SectionKey.treasury)), findsNothing);
      expect(homeActions(tester), contains(ManagementAction.collectionsDecide));
      expect(
        homeActions(tester),
        contains(ManagementAction.collectionsCashReceived),
      );
      // The admin's home shows no amounts now; it ends with settings.
      expect(find.textContaining('ج.م'), findsNothing);
      expect(find.textContaining('د.ل'), findsNothing);
      expect(find.byKey(HomeDashboard.settingsTileKey), findsOneWidget);
      expect(
        find.byKey(HomeShell.sectionKey(SectionKey.reports)),
        findsOneWidget,
      );
      expect(find.byKey(HomeShell.writeKey(SectionKey.reports)), findsNothing);
      expect(
        find.byKey(HomeShell.sectionKey(SectionKey.purchases)),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'rejected sign-in stays on the login screen and shows the server message',
    (tester) async {
      await pumpFakeApp(tester);
      await signIn(tester, username: 'employee.demo', password: 'wrong');

      expect(find.byKey(LoginScreen.submitKey), findsOneWidget);
      expect(find.text('بيانات الدخول غير صحيحة'), findsOneWidget);
      expect(find.byKey(HomeShell.shellKey), findsNothing);
    },
  );

  testWidgets('empty sign-in does not call the session', (tester) async {
    await pumpFakeApp(tester);
    await tester.tap(find.byKey(LoginScreen.submitKey));
    await tester.pump();

    expect(find.text(AppStrings.emptyCredentials), findsOneWidget);
    expect(find.byKey(HomeShell.shellKey), findsNothing);
  });
}
