import 'package:carealert/main.dart';
import 'package:carealert/services/app_services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:uuid/uuid.dart';

Future<void> waitFor(WidgetTester tester, Finder finder, {int tries = 80}) async {
  for (var i = 0; i < tries; i++) {
    await tester.pump(const Duration(milliseconds: 400));
    if (finder.evaluate().isNotEmpty) return;
  }
  final texts = find.byType(Text).evaluate().map((e) {
    final widget = e.widget as Text;
    return widget.data ?? widget.textSpan?.toPlainText() ?? '';
  }).where((text) => text.isNotEmpty).join(' | ');
  fail('Timed out waiting for $finder. Visible text: $texts');
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('shows a clear message when notification permission is denied', (tester) async {
    await AppServices.init(enableNotifications: true, enableSync: false);
    await AppServices.session.clear();
    await tester.pumpWidget(const CareAlertApp(skipInit: true));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('go_register')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('register_fullname')), 'Perm Vet');
    await tester.enterText(
      find.byKey(const Key('register_username')),
      'perm${const Uuid().v4().substring(0, 6)}',
    );
    await tester.enterText(find.byKey(const Key('register_password')), 'clinic12');
    await tester.enterText(find.byKey(const Key('register_confirm')), 'clinic12');
    await tester.tap(find.byKey(const Key('register_button')));
    await waitFor(tester, find.text('Clinic overview from local records'));
    await waitFor(tester, find.byKey(const Key('status_banner')));

    expect(find.byKey(const Key('status_banner')), findsOneWidget);
    expect(
      find.textContaining('Notification permission was denied'),
      findsWidgets,
    );
    await binding.convertFlutterSurfaceToImage();
    await tester.pump();
    await binding.takeScreenshot('09_denied_permission');
  });
}
