import 'package:carealert/main.dart';
import 'package:carealert/screens/animal_form_screen.dart';
import 'package:carealert/screens/login_screen.dart';
import 'package:carealert/services/app_services.dart';
import 'package:carealert/services/session_service.dart';
import 'package:carealert/widgets/temperature_reminder.dart';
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

  testWidgets('login form shows validation errors', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: LoginScreen(onLoggedIn: () {})),
    );
    await tester.tap(find.byKey(const Key('login_button')));
    await tester.pump();
    expect(find.text('Username is required'), findsOneWidget);
    expect(find.text('Password is required'), findsOneWidget);
  });

  testWidgets('animal form requires name, species, and enclosure', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: AnimalFormScreen()));
    await tester.ensureVisible(find.byKey(const Key('animal_save')));
    await tester.tap(find.byKey(const Key('animal_save')));
    await tester.pump();
    expect(find.text('Animal name is required'), findsOneWidget);
    expect(find.text('Species is required'), findsOneWidget);
    expect(find.text('Enclosure is required'), findsOneWidget);
  });

  testWidgets('temperature reminder timer is cancelled on dispose', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: TemperatureReminder(interval: Duration(milliseconds: 50)),
        ),
      ),
    );
    final state = tester.state<TemperatureReminderState>(
      find.byType(TemperatureReminder),
    );
    expect(state.isTimerActive, isTrue);

    await tester.pumpWidget(const MaterialApp(home: SizedBox()));
    expect(state.isTimerActive, isFalse);
  });

  testWidgets('app starts on the login screen when no session exists', (tester) async {
    await tester.pumpWidget(const CareAlertApp(skipInit: true));
    await tester.pumpAndSettle();
    expect(find.text('CareAlert login'), findsOneWidget);
  });
}
