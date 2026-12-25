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
  fail('Timed out waiting for $finder');
}

Future<void> openAnimals(WidgetTester tester) async {
  await tester.tap(
    find.descendant(
      of: find.byType(NavigationBar),
      matching: find.text('Animals'),
    ),
  );
  await waitFor(tester, find.byKey(const Key('add_animal')));
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  var surfaceReady = false;

  Future<void> shot(WidgetTester tester, String name) async {
    await tester.pumpAndSettle();
    if (!surfaceReady) {
      await binding.convertFlutterSurfaceToImage();
      surfaceReady = true;
      await tester.pump();
    }
    await binding.takeScreenshot(name);
  }

  testWidgets('capture CareAlert screens', (tester) async {
    await AppServices.init(enableNotifications: false, enableSync: false);
    await AppServices.session.clear();
    await tester.pumpWidget(const CareAlertApp(skipInit: true));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('go_register')));
    await tester.pumpAndSettle();
    await shot(tester, '01_register');

    final username = 'vet${const Uuid().v4().substring(0, 6)}';
    await tester.enterText(find.byKey(const Key('register_fullname')), 'Sarmad Vet');
    await tester.enterText(find.byKey(const Key('register_username')), username);
    await tester.enterText(find.byKey(const Key('register_password')), 'clinic12');
    await tester.enterText(find.byKey(const Key('register_confirm')), 'clinic12');
    await tester.tap(find.byKey(const Key('register_button')));
    await waitFor(tester, find.text('Clinic overview from local records'));
    await shot(tester, '17_dashboard');

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Profile'),
      ),
    );
    await waitFor(tester, find.byKey(const Key('logout_button')));
    await shot(tester, '20_profile');
    await tester.tap(find.byKey(const Key('logout_button')));
    await waitFor(tester, find.byKey(const Key('login_button')));
    await shot(tester, '02_login');

    await tester.enterText(find.byKey(const Key('login_username')), username);
    await tester.enterText(find.byKey(const Key('login_password')), 'clinic12');
    await tester.tap(find.byKey(const Key('login_button')));
    await waitFor(tester, find.text('Clinic overview from local records'));

    await openAnimals(tester);
    await tester.tap(find.byKey(const Key('add_animal')));
    await tester.pumpAndSettle();
    await shot(tester, '04_add_animal');
    await tester.enterText(find.byKey(const Key('animal_name')), 'Milo');
    await tester.enterText(find.byKey(const Key('animal_species')), 'Dog');
    await tester.enterText(find.byKey(const Key('animal_breed')), 'Mix');
    await tester.enterText(find.byKey(const Key('animal_enclosure')), 'Kennel A');
    await tester.tap(find.byKey(const Key('animal_save')));
    await waitFor(tester, find.text('Milo'));
    await shot(tester, '03_animal_list');

    await tester.tap(find.text('Dog • Kennel A'));
    await tester.pumpAndSettle();
    await shot(tester, '19_animal_profile');
    await tester.tap(find.byKey(const Key('edit_animal')));
    await tester.pumpAndSettle();
    await shot(tester, '05_edit_animal');
    await tester.pageBack();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('delete_animal')));
    await waitFor(tester, find.byKey(const Key('delete_dialog')));
    await shot(tester, '06_delete_dialog');
    await tester.tap(find.byKey(const Key('delete_cancel')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('add_care_log')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('log_details')), 'Morning medicine');
    await tester.tap(find.byKey(const Key('log_save')));
    await waitFor(tester, find.textContaining('medication'));
    await shot(tester, '07_care_logs');

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.emergency));
    await waitFor(tester, find.text('Emergency details'));
    await shot(tester, '08_emergency_details');
    await tester.tap(find.byKey(const Key('acknowledge_button')));
    await waitFor(tester, find.text('Acknowledged'));

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Alerts'),
      ),
    );
    await waitFor(tester, find.text('Alerts'));
    await shot(tester, '18_alerts');
  });
}
