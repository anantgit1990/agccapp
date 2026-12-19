import 'package:agcc_loans/l10n/app_localizations.dart';
import 'package:agcc_loans/screens/welcome_screen.dart';
import 'package:agcc_loans/theme.dart';
import 'package:agcc_loans/utils/format.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('welcome screen offers the three modules', (tester) async {
    tester.view.physicalSize = const Size(430, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: buildTheme(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const WelcomeScreen(),
    ));

    expect(find.text('Welcome to AG Capital Connect'), findsOneWidget);
    expect(find.text('Onboard as'), findsOneWidget);
    expect(find.text('Customer'), findsOneWidget);
    expect(find.text('Agent'), findsOneWidget);
    expect(find.text('Staff'), findsOneWidget);
  });

  test('compact rupee amounts', () {
    expect(inrCompact(2500000), '₹25L');
    expect(inrCompact(12000000), '₹1.2Cr');
    expect(inrCompact(85000), '₹85K');
    expect(parseAmount('25,00,000'), 2500000);
  });
}
