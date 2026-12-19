import 'package:agcc_loans/api/api_client.dart';
import 'package:agcc_loans/l10n/app_localizations.dart';
import 'package:agcc_loans/screens/customer/bank_balance_screen.dart';
import 'package:agcc_loans/screens/customer/cibil_score_screen.dart';
import 'package:agcc_loans/screens/customer/lead_checks.dart';
import 'package:agcc_loans/screens/customer/onboarding/finance_requirement_screen.dart';
import 'package:agcc_loans/screens/customer/onboarding/flow.dart';
import 'package:agcc_loans/screens/customer/onboarding/requirement_screen.dart';
import 'package:agcc_loans/state/auth_state.dart';
import 'package:agcc_loans/state/customer_draft.dart';
import 'package:agcc_loans/theme.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

import 'fixtures.dart';

Widget harness(Widget child, {ApiClient? client}) {
  final api = client ?? ApiClient(TokenStorage());
  return MultiProvider(
    providers: [
      Provider<ApiClient>.value(value: api),
      ChangeNotifierProvider(create: (_) => AuthState(api)),
      ChangeNotifierProvider(create: (_) => CustomerDraft()),
    ],
    child: MaterialApp(
      theme: buildTheme(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: child,
    ),
  );
}

void tallView(WidgetTester tester) {
  tester.view.physicalSize = const Size(430, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _noSubmit(
  BuildContext ctx, {
  required String requirement,
  int? amount,
  String? purpose,
  String? collateralType,
  String? businessType,
  String? businessVintage,
  int? annualTurnover,
  Map<String, Object?>? details,
  required String notes,
}) async {}

void main() {
  test('individual applicants skip the business-details step', () {
    expect(FlowSteps.newCustomer.steps.length, 7);
    final individual = FlowSteps.newCustomer.forApplicant(isBusiness: false);
    expect(individual.steps, ['registration', 'finance', 'cibil', 'abb', 'readiness', 'documents']);
    expect(FlowSteps.returning.forApplicant(isBusiness: true).steps.first, 'business');
  });

  testWidgets('funding requirements ask for amount and purpose', (tester) async {
    tallView(tester);
    final steps = FlowSteps.newCustomer.forApplicant(isBusiness: false);
    await tester.pumpWidget(harness(FinanceRequirementScreen(requirement: 'working_capital', steps: steps, onSubmit: _noSubmit, submitLabel: 'Check my options')));
    expect(find.text('Step 2 of 6'), findsOneWidget);
    expect(find.text('How much funding do you need?'), findsOneWidget);
    expect(find.text('Purpose of funding'), findsOneWidget);
    expect(find.text('Debt Consolidation'), findsOneWidget);
  });

  testWidgets('service requirements ask for a description instead', (tester) async {
    tallView(tester);
    await tester.pumpWidget(harness(
      FinanceRequirementScreen(requirement: 'credit_assessment', steps: FlowSteps.returning, onSubmit: _noSubmit, submitLabel: 'Check my options'),
    ));
    expect(find.text('Purpose of funding'), findsNothing);
    expect(find.text('Describe your requirement'), findsOneWidget);
  });

  testWidgets('requirement screen enables Continue once something is picked', (tester) async {
    tallView(tester);
    await tester.pumpWidget(harness(const RequirementScreen(steps: FlowSteps.newCustomer)));
    expect(find.text('Product'), findsOneWidget);
    expect(find.text('Personal Finance'), findsOneWidget);

    FilledButton button() => tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue'));
    expect(button().onPressed, isNull);

    // Groups start collapsed: expand "Product", then pick an option.
    await tester.tap(find.text('Product'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Unsecured Business Loan'));
    await tester.pump();
    expect(button().onPressed, isNotNull);
  });

  testWidgets('CIBIL step asks for consent, then shows the soft-pull score', (tester) async {
    tallView(tester);
    FlutterSecureStorage.setMockInitialValues({});
    Map<String, dynamic>? sent;
    final mock = MockClient((req) async {
      final body = switch ((req.method, req.url.path)) {
        ('GET', '/api/customer/credit-score') => null,
        ('GET', '/api/customer/profile') => profile,
        ('POST', '/api/customer/credit-score') => () {
            sent = jsonDecode(req.body);
            return creditScore;
          }(),
        _ => throw StateError('unexpected ${req.method} ${req.url.path}'),
      };
      return http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json'});
    });
    final api = http.runWithClient(() => ApiClient(TokenStorage()), () => mock);
    final steps = FlowSteps.newCustomer.forApplicant(isBusiness: false);
    await tester.pumpWidget(harness(CibilScoreScreen(steps: steps), client: api));
    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 80));
      }
    }

    await settle();

    expect(find.text('Step 3 of 6'), findsOneWidget);
    expect(find.textContaining('soft enquiry'), findsOneWidget);
    Finder check() => find.widgetWithText(FilledButton, 'Check my CIBIL score');
    expect(tester.widget<FilledButton>(check()).onPressed, isNull);

    await tester.enterText(find.widgetWithText(TextFormField, 'PAN number'), 'abcde1234f');
    await tester.tap(find.text('Male'));
    await tester.tap(find.byType(Switch));
    await tester.pump();
    await tester.tap(check());
    await settle();

    expect(sent, {'pan': 'ABCDE1234F', 'full_name': profile['full_name'], 'gender': 'male', 'consent': true});
    expect(find.text('762/900', findRichText: true), findsOneWidget);
    expect(find.text('Excellent'), findsOneWidget);
    expect(find.text('••••••234F'), findsOneWidget);

    // Edit details: back to the form with name and gender kept, PAN and consent asked again.
    await tester.tap(find.text('Edit details'));
    await tester.pump();
    expect(find.text('762/900', findRichText: true), findsNothing);
    expect(tester.widget<TextFormField>(find.widgetWithText(TextFormField, 'Name as per PAN card')).controller!.text,
        creditScore['name']);
    expect(tester.widget<TextFormField>(find.widgetWithText(TextFormField, 'PAN number')).controller!.text, isEmpty);
    expect(tester.widget<FilledButton>(check()).onPressed, isNull);
    await tester.tap(find.text('Keep my previous result'));
    await tester.pump();
    expect(find.text('762/900', findRichText: true), findsOneWidget);
  });

  testWidgets('ABB step connects the bank through the Account Aggregator', (tester) async {
    tallView(tester);
    FlutterSecureStorage.setMockInitialValues({});
    final calls = <String>[];
    final mock = MockClient((req) async {
      calls.add('${req.method} ${req.url.path}');
      final body = switch ((req.method, req.url.path)) {
        ('GET', '/api/customer/bank/abb') => null,
        // Sandbox: no consent screen, approved at once.
        ('POST', '/api/customer/bank/aa/consents') => {'id': 'k1', 'status': 'pending', 'url': null},
        ('POST', '/api/customer/bank/aa/consents/k1/refresh') => {'id': 'k1', 'status': 'completed', 'check': bankCheck},
        _ => throw StateError('unexpected ${req.method} ${req.url.path}'),
      };
      return http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json; charset=utf-8'});
    });
    final api = http.runWithClient(() => ApiClient(TokenStorage()), () => mock);
    final steps = FlowSteps.newCustomer.forApplicant(isBusiness: false);
    await tester.pumpWidget(harness(BankBalanceScreen(steps: steps), client: api));
    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 80));
      }
    }

    await settle();
    expect(find.text('Step 4 of 6'), findsOneWidget);
    expect(find.text('Upload bank statement'), findsOneWidget);
    await tester.tap(find.text('Connect bank securely'));
    await settle();

    expect(calls, ['GET /api/customer/bank/abb', 'POST /api/customer/bank/aa/consents', 'POST /api/customer/bank/aa/consents/k1/refresh']);
    expect(find.text('₹12,45,678'), findsOneWidget);
    expect(find.text('Verified from bank'), findsOneWidget);
    expect(find.text('Oct 2026'), findsOneWidget);
    expect(find.text('Continue  →'), findsOneWidget);

    // Change source: the options come back, and cancelling restores the result.
    await tester.tap(find.text('Use another bank or upload a statement'));
    await tester.pump();
    expect(find.text('Connect bank securely'), findsOneWidget);
    expect(find.text('Upload bank statement'), findsOneWidget);
    await tester.tap(find.text('Keep my previous result'));
    await tester.pump();
    expect(find.text('₹12,45,678'), findsOneWidget);
  });

  testWidgets('agent CIBIL check needs the OTP the customer receives', (tester) async {
    tallView(tester);
    FlutterSecureStorage.setMockInitialValues({});
    final calls = <String>[];
    Map<String, dynamic>? pulled;
    const base = '/api/agent/leads/c1/checks';
    final mock = MockClient((req) async {
      calls.add('${req.method} ${req.url.path}');
      final body = switch ((req.method, req.url.path)) {
        ('GET', base) => {...leadChecks, 'credit_score': null},
        ('POST', '$base/consent-otp') => {'consent_request_id': 'r1', 'masked_phone': '+91 ••••••3210', 'expires_in': 300},
        ('POST', '$base/credit-score') => () {
            pulled = jsonDecode(req.body);
            return creditScore;
          }(),
        _ => throw StateError('unexpected ${req.method} ${req.url.path}'),
      };
      return http.Response(jsonEncode(body), 200, headers: {'content-type': 'application/json; charset=utf-8'});
    });
    final api = http.runWithClient(() => ApiClient(TokenStorage()), () => mock);
    await tester.pumpWidget(harness(CibilScoreScreen(lead: LeadChecks.agent('c1')), client: api));
    Future<void> settle() async {
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 80));
      }
    }

    await settle();
    expect(find.textContaining('Checking for Venkatanarasimha'), findsOneWidget);
    // No in-app consent switch: the customer consents with the OTP on their phone.
    expect(find.byType(Switch), findsNothing);
    await tester.enterText(find.widgetWithText(TextFormField, 'PAN number'), 'ABCDE1234F');
    await tester.tap(find.text('Male'));
    await tester.pump();
    await tester.tap(find.text('Send consent OTP to customer'));
    await settle();
    expect(calls.last, 'POST $base/consent-otp');
    expect(pulled, isNull);
    expect(find.textContaining('+91 ••••••3210'), findsWidgets);

    await tester.enterText(find.descendant(of: find.byType(BottomSheet), matching: find.byType(TextField)).first, '123456');
    await settle();
    expect(pulled, {
      'pan': 'ABCDE1234F',
      'full_name': 'Venkatanarasimha Rajuvaripeta Subramanyam',
      'gender': 'male',
      'consent_request_id': 'r1',
      'otp': '123456',
    });
    expect(find.text('762/900', findRichText: true), findsOneWidget);
  });

  testWidgets('after a lead: CIBIL, then bank balance, then home (never back to the form)', (tester) async {
    tallView(tester);
    FlutterSecureStorage.setMockInitialValues({});
    final api = http.runWithClient(() => ApiClient(TokenStorage()), () => mockApi());
    // Stands in for the agent home; the lead form has already been replaced by the checks.
    await tester.pumpWidget(harness(
      Builder(
        builder: (context) => Scaffold(
          body: TextButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(
              builder: (_) => CibilScoreScreen(lead: LeadChecks.agent('c1'), continueToBankBalance: true),
            )),
            child: const Text('agent home'),
          ),
        ),
      ),
      client: api,
    ));
    Future<void> settle() async {
      for (var i = 0; i < 8; i++) {
        await tester.pump(const Duration(milliseconds: 80));
      }
    }

    await tester.tap(find.text('agent home'));
    await settle();
    expect(find.text('762/900', findRichText: true), findsOneWidget);
    await tester.tap(find.text('Continue  →'));
    await settle();
    expect(find.text('Average Bank Balance'), findsOneWidget);
    expect(find.text('₹12,45,678'), findsOneWidget);
    await tester.tap(find.text('Continue  →'));
    await settle();
    expect(find.text('agent home'), findsOneWidget);
    expect(find.byType(CibilScoreScreen), findsNothing);
    expect(find.byType(BankBalanceScreen), findsNothing);
  });
}
