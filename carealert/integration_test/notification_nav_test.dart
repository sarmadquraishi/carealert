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
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('notification tap opens emergency details after login', (tester) async {
    await AppServices.init(enableNotifications: false, enableSync: false);
    await AppServices.session.clear();
    await tester.pumpWidget(const CareAlertApp(skipInit: true));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('go_register')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('register_fullname')), 'Test Vet');
    await tester.enterText(
      find.byKey(const Key('register_username')),
      'vet${const Uuid().v4().substring(0, 6)}',
    );
    await tester.enterText(find.byKey(const Key('register_password')), 'clinic12');
    await tester.enterText(find.byKey(const Key('register_confirm')), 'clinic12');
    await tester.tap(find.byKey(const Key('register_button')));
    await waitFor(tester, find.text('Clinic overview from local records'));

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Animals'),
      ),
    );
    await waitFor(tester, find.byKey(const Key('add_animal')));
    await tester.tap(find.byKey(const Key('add_animal')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('animal_name')), 'Milo');
    await tester.enterText(find.byKey(const Key('animal_species')), 'Dog');
    await tester.enterText(find.byKey(const Key('animal_enclosure')), 'Kennel A');
    await tester.tap(find.byKey(const Key('animal_save')));
    await waitFor(tester, find.text('Milo'));

    final animals = await AppServices.db.getAnimals();
    final animal = animals.lastWhere(
      (item) => item.name == 'Milo' && item.enclosure == 'Kennel A',
    );
    final incident = await AppServices.notifications.createLocalEmergency(
      animalId: animal.id,
      enclosure: animal.enclosure,
    );

    // Same path used when a notification is tapped.
    AppServices.notifications.onTap?.call(incident.id);
    await waitFor(tester, find.text('Emergency details'));

    expect(find.text('Emergency details'), findsOneWidget);
    expect(find.byKey(const Key('emergency_details')), findsOneWidget);
    expect(find.textContaining('Kennel A'), findsWidgets);
    expect(find.byKey(const Key('acknowledge_button')), findsOneWidget);
  });
}
