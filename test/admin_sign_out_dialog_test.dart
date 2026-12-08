import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mcq_test_app/features/admin/widgets/admin_sign_out_dialog.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  Future<bool?> showSignOutAtSize(
    WidgetTester tester,
    Size size,
    Future<void> Function() action,
  ) async {
    tester.view.devicePixelRatio = 1.0;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);

    bool? outcome;
    await tester.pumpWidget(
      MaterialApp(
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: ElevatedButton(
                onPressed: () async {
                  outcome = await AdminSignOutDialog.show(context);
                },
                child: const Text('Trigger'),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Trigger'));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byType(AdminSignOutDialog), findsOneWidget);
    expect(find.text('Sign Out'), findsOneWidget);
    expect(find.text('Admin Console Session'), findsOneWidget);
    expect(
      find.text('Are you sure you want to log out of the admin panel?'),
      findsOneWidget,
    );

    await action();
    await tester.pumpAndSettle();
    return outcome;
  }

  testWidgets('AdminSignOutDialog cancels and confirms cleanly across viewports', (
    tester,
  ) async {
    final cancelResult = await showSignOutAtSize(
      tester,
      const Size(360, 800),
      () => tester.tap(find.widgetWithText(OutlinedButton, 'Cancel')),
    );
    expect(cancelResult, isFalse);

    final confirmResult = await showSignOutAtSize(
      tester,
      const Size(1440, 900),
      () => tester.tap(find.widgetWithText(ElevatedButton, 'Log Out')),
    );
    expect(confirmResult, isTrue);
  });
}
