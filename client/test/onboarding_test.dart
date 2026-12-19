import 'package:agcc_loans/api/api_client.dart';
import 'package:agcc_loans/l10n/app_localizations.dart';
import 'package:agcc_loans/models/kyc.dart';
import 'package:agcc_loans/screens/agent/language_sheet.dart';
import 'package:agcc_loans/screens/agent/onboarding/details_screen.dart';
import 'package:agcc_loans/screens/agent/onboarding/onboarding_form.dart';
import 'package:agcc_loans/screens/agent/onboarding/validators.dart';
import 'package:agcc_loans/state/locale_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Appends the Verhoeff check digit (same algorithm as backend/tests/helpers.py).
String withCheckDigit(String prefix) {
  for (var d = 0; d < 10; d++) {
    if (isValidAadhaarOrVid('$prefix$d')) return '$prefix$d';
  }
  throw StateError('unreachable');
}

Widget harness(Widget child) => MultiProvider(
      providers: [
        Provider<ApiClient>.value(value: ApiClient(TokenStorage())),
        ChangeNotifierProvider(create: (_) => LocaleState()),
      ],
      child: MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: child,
      ),
    );

final kyc = KycDetails(
  sessionId: 's1',
  name: 'Anant Kumar Gupta',
  dateOfBirth: DateTime(1990, 8, 15),
  address: '12, MG Road, Bengaluru',
  aadhaarLast4: '1234',
  provider: 'sandbox',
);

void main() {
  group('validators', () {
    test('Aadhaar and VID', () {
      final aadhaar = withCheckDigit('23456789012');
      expect(isValidAadhaarOrVid(aadhaar), isTrue);
      expect(isValidAadhaarOrVid('${aadhaar.substring(0, 4)} ${aadhaar.substring(4, 8)} ${aadhaar.substring(8)}'),
          isTrue);
      // Aadhaar never starts with 0 or 1, whatever the check digit.
      for (var d = 0; d < 10; d++) {
        expect(isValidAadhaarOrVid('1345678901$d'.padRight(12, '0')), isFalse);
      }
      expect(isValidAadhaarOrVid(withCheckDigit('912345678901234')), isTrue);
      expect(isValidAadhaarOrVid('2345'), isFalse);
    });

    test('PAN, IFSC, GSTIN', () {
      expect(isValidPan('ABCDE1234F'), isTrue);
      expect(isValidPan('abcde1234f'), isTrue);
      expect(isValidPan('ABCD1234F'), isFalse);
      expect(isValidIfsc('HDFC0001234'), isTrue);
      expect(isValidIfsc('HDFC1001234'), isFalse, reason: '5th character must be 0');
      expect(isValidGstin('27AAPFU0939F1ZV'), isTrue);
      expect(isValidGstin('27AAPFU0939F1ZW'), isFalse, reason: 'bad checksum');
    });

    test('email, account, PIN code, referral', () {
      expect(isValidEmail('a@b.in'), isTrue);
      expect(isValidEmail('a@b'), isFalse);
      expect(isValidAccount('123456789'), isTrue);
      expect(isValidAccount('12345678'), isFalse);
      expect(isValidPincode('560038'), isTrue);
      expect(isValidPincode('060038'), isFalse);
      expect(isValidReferral('AB-12'), isTrue);
      expect(isValidReferral('a b'), isFalse);
    });
  });

  testWidgets('language sheet saves the chosen language', (tester) async {
    SharedPreferences.setMockInitialValues({});
    late LocaleState locale;
    await tester.pumpWidget(harness(Builder(builder: (context) {
      locale = context.read<LocaleState>();
      return Scaffold(
        body: TextButton(onPressed: () => showLanguageSheet(context), child: const Text('open')),
      );
    })));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    expect(find.text('Choose your preferred language'), findsOneWidget);
    expect(find.text('தமிழ்'), findsOneWidget);
    await tester.tap(find.text('हिंदी'));
    await tester.tap(find.text('Ok, got it'));
    await tester.pumpAndSettle();
    expect(locale.code, 'hi');
  });

  group('details form conditional fields', () {
    Future<void> pumpForm(WidgetTester tester) async {
      tester.view.physicalSize = const Size(1200, 6000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(harness(DetailsScreen(kyc: kyc)));
    }

    testWidgets('communication address appears when the switch is turned off', (tester) async {
      await pumpForm(tester);
      expect(find.text('Anant Kumar Gupta'), findsWidgets, reason: 'pre-filled from e-KYC');
      expect(find.text('15-08-1990'), findsOneWidget);
      expect(find.text('Address line 1'), findsNothing);
      await tester.tap(find.text('Communication address same as Aadhaar'));
      await tester.pump();
      expect(find.text('Address line 1'), findsOneWidget);
      expect(find.text('PIN code'), findsOneWidget);
    });

    testWidgets('entity name appears only for non-individual entities', (tester) async {
      await pumpForm(tester);
      expect(find.text('Entity name'), findsNothing);

      await tester.tap(find.text('Entity type'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Individual').last);
      await tester.pumpAndSettle();
      expect(find.text('Entity name'), findsNothing);

      await tester.tap(find.text('Individual').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Partnership').last);
      await tester.pumpAndSettle();
      expect(find.text('Entity name'), findsOneWidget);
    });

    testWidgets('GST number appears when GST switch is on', (tester) async {
      await pumpForm(tester);
      expect(find.text('Enter GST number'), findsNothing);
      await tester.tap(find.byType(Switch).last);
      await tester.pump();
      expect(find.text('Enter GST number'), findsOneWidget);
    });

    testWidgets('submitting an empty form shows errors instead of calling the API', (tester) async {
      await pumpForm(tester);
      await tester.tap(find.text('Agree and submit'));
      await tester.pump();
      expect(find.text('Please correct the highlighted fields'), findsOneWidget);
      expect(find.text('Enter a valid email ID'), findsOneWidget);
      expect(find.text('Please take a selfie'), findsOneWidget);
      expect(find.text('Please accept the terms and conditions'), findsOneWidget);
    });
  });

  group('field errors', () {
    testWidgets('fields scrolled off-screen are still validated, and the first one is brought into view',
        (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(harness(DetailsScreen(kyc: kyc)));

      // Jump to the bottom, as a user does before pressing the button.
      await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -5000));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Agree and submit'));
      await tester.pumpAndSettle();

      // Errors exist for fields far above the button...
      expect(find.text('Enter a valid email ID'), findsOneWidget);
      expect(find.text('Enter a valid PAN, e.g. ABCDE1234F'), findsOneWidget);
      // ...and the first one (email) has been scrolled into view.
      final emailError = tester.getRect(find.text('Enter a valid email ID'));
      expect(emailError.top, greaterThan(0));
      expect(emailError.bottom, lessThan(800));
    });

    test('server field errors are parsed per field', () async {
      final api = http.runWithClient(
        () => ApiClient(TokenStorage()),
        () => MockClient((_) async => http.Response(
              '{"detail": ['
              '{"loc": ["body", "data", "pan"], "msg": "This PAN is already registered"},'
              '{"loc": ["body", "data", "comm_address", "pincode"], "msg": "Value error, Bad PIN"},'
              '{"loc": ["body", "data"], "msg": "Form-level problem"}]}',
              409,
              headers: {'content-type': 'application/json'},
            )),
      );
      try {
        await api.postPublic('/x');
        fail('expected ApiException');
      } on ApiException catch (e) {
        expect(e.fieldErrors, {
          'pan': 'This PAN is already registered',
          'comm_address.pincode': 'Bad PIN',
          '': 'Form-level problem',
        });
      }
    });

    test('a server error takes precedence over the field check', () {
      final form = OnboardingForm(kyc);
      String? local(String? v) => null;
      expect(form.validator('pan', local)('ABCDE1234F'), isNull);
      form.serverErrors['pan'] = 'This PAN is already registered';
      expect(form.validator('pan', local)('ABCDE1234F'), 'This PAN is already registered');
      form.dispose();
    });
  });
}
