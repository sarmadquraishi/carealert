import 'package:carealert/screens/animal_form_screen.dart';
import 'package:carealert/services/app_services.dart';
import 'package:carealert/services/session_service.dart';
import 'package:carealert/utils/validators.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

import 'helpers/test_db.dart';

Future<void> setupServices() async {
  sqfliteFfiInit();
  final db = await openTestDatabase();
  await AppServices.init(
    database: db,
    sessionStore: MemorySessionStore(),
    enableNotifications: false,
    enableSync: false,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    await setupServices();
  });

  testWidgets('blank and very long clinic fields are rejected', (tester) async {
    expect(Validators.animalName('   '), 'Animal name is required');
    expect(
      Validators.animalName('A' * 61),
      'Animal name must be 60 characters or fewer',
    );
    expect(Validators.careDetails(''), 'Details is required');
    expect(
      Validators.careDetails('D' * 501),
      'Details must be 500 characters or fewer',
    );
    expect(Validators.animalName('Milo'), isNull);
  });

  testWidgets('animal form warns before leaving with unsaved changes', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) {
            return Scaffold(
              body: TextButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AnimalFormScreen()),
                  );
                },
                child: const Text('Open form'),
              ),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('Open form'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('animal_name')), 'Milo');
    await tester.pump();

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('unsaved_dialog')), findsOneWidget);

    await tester.tap(find.byKey(const Key('unsaved_stay')));
    await tester.pumpAndSettle();
    expect(find.text('Add animal'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('unsaved_leave')));
    await tester.pumpAndSettle();
    expect(find.text('Open form'), findsOneWidget);
  });

  testWidgets('save stays disabled while a save is already running', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AnimalFormScreen()));
    await tester.enterText(find.byKey(const Key('animal_name')), 'Milo');
    await tester.enterText(find.byKey(const Key('animal_species')), 'Dog');
    await tester.enterText(find.byKey(const Key('animal_enclosure')), 'A1');
    await tester.ensureVisible(find.byKey(const Key('animal_save')));
    await tester.tap(find.byKey(const Key('animal_save')));
    await tester.pump();
    final button = tester.widget<FilledButton>(find.byKey(const Key('animal_save')));
    expect(button.onPressed, isNull);
    await tester.pump(const Duration(milliseconds: 300));
  });
}
