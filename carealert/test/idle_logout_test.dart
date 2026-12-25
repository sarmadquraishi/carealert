import 'package:carealert/widgets/idle_logout.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('auto-logout fires after the idle timeout', (tester) async {
    var loggedOut = false;
    await tester.pumpWidget(
      MaterialApp(
        home: IdleLogout(
          timeout: const Duration(minutes: 10),
          onIdle: () => loggedOut = true,
          child: const Scaffold(body: Text('Clinic')),
        ),
      ),
    );

    expect(loggedOut, isFalse);
    await tester.pump(const Duration(minutes: 9));
    expect(loggedOut, isFalse);

    await tester.tap(find.text('Clinic'));
    await tester.pump(const Duration(minutes: 9));
    expect(loggedOut, isFalse);

    await tester.pump(const Duration(minutes: 1));
    expect(loggedOut, isTrue);
  });
}
