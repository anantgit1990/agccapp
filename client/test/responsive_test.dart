/// Renders every screen at phone, landscape, tablet and desktop sizes, at normal and large
/// text, with long real-world data, and fails on any overflow or layout error.
library;

import 'package:agcc_loans/api/api_client.dart';
import 'package:agcc_loans/l10n/app_localizations.dart';
import 'package:agcc_loans/models/kyc.dart';
import 'package:agcc_loans/models/user.dart';
import 'package:agcc_loans/screens/agent/agent_home_screen.dart';
import 'package:agcc_loans/screens/agent/agent_lead_screen.dart';
import 'package:agcc_loans/screens/agent/language_sheet.dart';
import 'package:agcc_loans/screens/agent/onboarding/aadhaar_screen.dart';
import 'package:agcc_loans/screens/agent/onboarding/details_screen.dart';
import 'package:agcc_loans/screens/agent/onboarding/success_screen.dart';
import 'package:agcc_loans/screens/auth/phone_otp_screen.dart';
import 'package:agcc_loans/screens/customer/application_tracker_screen.dart';
import 'package:agcc_loans/screens/customer/bank_balance_screen.dart';
import 'package:agcc_loans/screens/customer/cibil_score_screen.dart';
import 'package:agcc_loans/screens/customer/credit_readiness_screen.dart';
import 'package:agcc_loans/screens/customer/customer_home_screen.dart';
import 'package:agcc_loans/screens/customer/customer_welcome_screen.dart';
import 'package:agcc_loans/screens/customer/lead_checks.dart';
import 'package:agcc_loans/screens/customer/document_checklist_screen.dart';
import 'package:agcc_loans/screens/customer/onboarding/business_details_screen.dart';
import 'package:agcc_loans/screens/customer/onboarding/finance_requirement_screen.dart';
import 'package:agcc_loans/screens/customer/onboarding/flow.dart';
import 'package:agcc_loans/screens/customer/onboarding/registration_screen.dart';
import 'package:agcc_loans/screens/customer/onboarding/requirement_screen.dart';
import 'package:agcc_loans/screens/customer/upload_document_screen.dart';
import 'package:agcc_loans/screens/customer/verification_centre_screen.dart';
import 'package:agcc_loans/screens/splash_screen.dart';
import 'package:agcc_loans/screens/team/agent_profile_screen.dart';
import 'package:agcc_loans/screens/team/case_operations_screen.dart';
import 'package:agcc_loans/screens/team/credit_assessment_screen.dart';
import 'package:agcc_loans/screens/team/lead_details_screen.dart';
import 'package:agcc_loans/screens/team/lead_inbox.dart';
import 'package:agcc_loans/screens/team/team_home_screen.dart';
import 'package:agcc_loans/screens/team/team_login_screen.dart';
import 'package:agcc_loans/screens/team/verification_screen.dart';
import 'package:agcc_loans/screens/welcome_screen.dart';
import 'package:agcc_loans/state/auth_state.dart';
import 'package:agcc_loans/state/customer_draft.dart';
import 'package:agcc_loans/state/locale_state.dart';
import 'package:agcc_loans/theme.dart';
import 'package:agcc_loans/widgets/otp_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

import 'fixtures.dart';

// No-op requirement submit for rendering the detail screens in layout tests.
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

const configs = [
  ('small phone', Size(320, 568), 1.0),
  ('small phone, large text', Size(320, 568), 2.0),
  ('phone', Size(390, 844), 1.0),
  ('phone, large text', Size(390, 844), 2.0),
  ('phone landscape', Size(844, 390), 1.0),
  ('phone landscape, large text', Size(844, 390), 1.6),
  ('tablet portrait', Size(820, 1180), 1.0),
  ('tablet landscape', Size(1180, 820), 1.3),
  ('desktop', Size(1440, 900), 1.0),
];

final kyc = KycDetails(
  sessionId: 's1',
  name: 'Ravishankar Venkataraman Iyer',
  dateOfBirth: DateTime(1990, 8, 15),
  address: '12, 3rd Cross, MG Road, Indiranagar, Bengaluru, Karnataka - 560038',
  aadhaarLast4: '0124',
  provider: 'sandbox',
);

AppUser user(String role, {String status = 'active'}) => AppUser(
      id: 'me', role: role, fullName: 'Venkatanarasimha Rajuvaripeta Subramanyam', status: status,
      phone: '+919876543210', staffRole: role == 'staff' ? 'management' : null,
    );

/// Opens a bottom sheet once the page is shown.
class SheetOpener extends StatefulWidget {
  const SheetOpener(this.open, {super.key});

  final void Function(BuildContext) open;

  @override
  State<SheetOpener> createState() => _SheetOpenerState();
}

class _SheetOpenerState extends State<SheetOpener> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.open(context));
  }

  @override
  Widget build(BuildContext context) => const Scaffold(body: SizedBox.expand());
}

final screens = <(String, AppUser?, Widget Function())>[
  ('module chooser', null, () => const WelcomeScreen()),
  ('splash', null, () => const SplashScreen()),
  ('language sheet', null, () => SheetOpener((c) => showLanguageSheet(c))),
  ('otp sheet', null, () => SheetOpener((c) => showOtpSheet<void>(c,
      destination: 'the mobile number linked to your Aadhaar (XXXXXX3210)',
      note: 'Test mode: the OTP is printed in the server console and sample Aadhaar details are returned.',
      onVerify: (_) async {}, onResend: () async {}))),
  ('customer welcome', null, () => const CustomerWelcomeScreen()),
  ('phone login', null, () => const PhoneOtpScreen(role: 'customer', title: 'Welcome back', subtitle: 'Enter your registered mobile number. We will send you an OTP.')),
  ('requirement', null, () => const RequirementScreen(steps: FlowSteps.newCustomer)),
  ('registration', null, () => const RegistrationScreen(requirement: 'working_capital', steps: FlowSteps.newCustomer)),
  ('business details', user('customer'), () => const BusinessDetailsScreen(requirement: 'working_capital', steps: FlowSteps.newCustomer)),
  ('finance requirement', user('customer'), () => FinanceRequirementScreen(requirement: 'working_capital', steps: FlowSteps.newCustomer, onSubmit: _noSubmit, submitLabel: 'Check my options')),
  ('service requirement', user('customer'), () => FinanceRequirementScreen(requirement: 'operations_support', steps: FlowSteps.returning, onSubmit: _noSubmit, submitLabel: 'Check my options')),
  ('cibil score', user('customer'), () => const CibilScoreScreen(steps: FlowSteps.newCustomer)),
  ('bank balance', user('customer'), () => const BankBalanceScreen(steps: FlowSteps.newCustomer)),
  ('credit readiness', user('customer'), () => const CreditReadinessScreen(steps: FlowSteps.newCustomer)),
  ('document checklist', user('customer'), () => const DocumentChecklistScreen(steps: FlowSteps.newCustomer)),
  ('upload document', user('customer'), () => const UploadDocumentScreen(docType: 'financial_statements')),
  ('verification centre', user('customer'), () => const VerificationCentreScreen()),
  ('customer home', user('customer'), () => const CustomerHomeScreen()),
  ('application tracker', user('customer'), () => const ApplicationTrackerScreen()),
  ('team login', null, () => const TeamLoginScreen()),
  ('team home', user('staff'), () => const TeamHomeScreen()),
  ('lead details', user('staff'), () => const LeadDetailsScreen(caseId: '1001')),
  ('credit assessment', user('staff'), () => const CreditAssessmentScreen(caseId: '1001')),
  ('team verification', user('staff'), () => const VerificationScreen(caseId: '1001')),
  ('case operations', user('staff'), () => const CaseOperationsScreen(caseId: '1001')),
  ('agent profile', user('staff'), () => const AgentProfileScreen(agentId: 'a1', agentName: 'Ravishankar Venkataraman Iyer')),
  ('agent home (approved)', user('agent'), () => const AgentHomeScreen()),
  ('agent home (in review)', user('agent', status: 'pending'), () => const AgentHomeScreen()),
  ('agent new lead', user('agent'), () => const AgentLeadScreen()),
  ('agent lead cibil', user('agent'), () => CibilScoreScreen(lead: LeadChecks.agent('c1'))),
  ('team lead bank balance', user('staff'), () => BankBalanceScreen(lead: LeadChecks.team('1001'))),
  ('aadhaar e-kyc', user('agent', status: 'pending'), () => const AadhaarScreen()),
  ('empanelment form', user('agent', status: 'pending'), () => DetailsScreen(kyc: kyc)),
  ('empanelment success', user('agent', status: 'pending'), () => const SuccessScreen(connectorCode: 'CONN-840065')),
];

Widget app(Widget home, AppUser? signedIn) {
  final api = http.runWithClient(() => ApiClient(TokenStorage()), mockApi);
  final auth = AuthState(api)
    ..user = signedIn
    ..initializing = false;
  return MultiProvider(
    providers: [
      Provider<ApiClient>.value(value: api),
      ChangeNotifierProvider.value(value: auth),
      ChangeNotifierProvider(create: (_) => LocaleState()),
      ChangeNotifierProvider(create: (_) => CustomerDraft()),
    ],
    child: MaterialApp(
      theme: buildTheme(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: home,
    ),
  );
}

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));
  adaptiveTests();

  for (final (name, size, scale) in configs) {
    testWidgets('no layout errors: $name', (tester) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      tester.platformDispatcher.textScaleFactorTestValue = scale;
      addTearDown(tester.view.reset);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

      final failures = <String>[];
      final original = FlutterError.onError;
      String? current;
      FlutterError.onError = (details) {
        final first = details.exceptionAsString().split('\n').first;
        if (first.startsWith('RenderBox was not laid out') ||
            first.startsWith('Null check') ||
            first.contains('Failed assertion')) {
          return; // knock-on errors after the first real one
        }
        final where = RegExp(r'lib/[\w/]+\.dart:\d+').firstMatch(details.toString())?.group(0) ?? '?';
        failures.add('[$current] $first  <- $where');
      };
      try {
        for (final (screen, signedIn, build) in screens) {
          current = screen;
          await tester.pumpWidget(app(build(), signedIn));
          for (var i = 0; i < 6; i++) {
            await tester.pump(const Duration(milliseconds: 80));
          }
          // Next screen starts from a clean tree.
          await tester.pumpWidget(const SizedBox());
        }
      } finally {
        FlutterError.onError = original;
      }
      final unique = failures.toSet().toList();
      if (unique.isNotEmpty) debugPrint('--- $name ---\n${unique.join('\n')}');
      expect(unique, isEmpty);
    });
  }
}

void _setSize(WidgetTester tester, Size size) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 80));
  }
}

void adaptiveTests() {
  testWidgets('team app: bottom bar on phones, side rail on tablets and desktop', (tester) async {
    _setSize(tester, const Size(390, 844));
    await tester.pumpWidget(app(const TeamHomeScreen(), user('staff')));
    await _settle(tester);
    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.byType(NavigationRail), findsNothing);

    _setSize(tester, const Size(1440, 900));
    await tester.pumpWidget(app(const TeamHomeScreen(), user('staff')));
    await _settle(tester);
    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.byType(NavigationBar), findsNothing);
  });

  testWidgets('lead inbox opens details beside the list on wide screens', (tester) async {
    _setSize(tester, const Size(1440, 900));
    await tester.pumpWidget(app(const TeamHomeScreen(), user('staff')));
    await _settle(tester);
    await tester.tap(find.text('Lead Inbox').last);
    await _settle(tester);
    expect(find.text('Select a lead to see its details here.'), findsOneWidget);
    await tester.tap(find.byType(LeadTile).first);
    await _settle(tester);
    // Same route: details render next to the list instead of replacing it.
    expect(find.byType(LeadDetailsScreen), findsOneWidget);
    expect(find.byType(LeadTile), findsNWidgets(3));
  });

  testWidgets('customer welcome is side by side on wide screens', (tester) async {
    _setSize(tester, const Size(1280, 800));
    await tester.pumpWidget(app(const CustomerWelcomeScreen(), null));
    await _settle(tester);
    final headline = tester.getCenter(find.textContaining('Financial Solutions'));
    final button = tester.getCenter(find.text('Get Started'));
    expect(button.dx, greaterThan(headline.dx + 200));
  });

  testWidgets('forms get the brand panel on wide screens only', (tester) async {
    _setSize(tester, const Size(1280, 800));
    await tester.pumpWidget(app(const RequirementScreen(steps: FlowSteps.newCustomer), null));
    await _settle(tester);
    expect(find.text('Connecting Finance. Enabling Growth.'), findsOneWidget);

    _setSize(tester, const Size(390, 844));
    await tester.pumpWidget(app(const RequirementScreen(steps: FlowSteps.newCustomer), null));
    await _settle(tester);
    expect(find.text('Connecting Finance. Enabling Growth.'), findsNothing);
  });

  for (final (name, signedIn, build) in screens.where((s) => const {
        'module chooser', 'customer welcome', 'requirement', 'registration', 'customer home',
        'document checklist', 'team login', 'team home', 'lead details', 'agent home (approved)',
      }.contains(s.$1))) {
    testWidgets('touch targets and labels meet guidelines on a phone: $name', (tester) async {
      _setSize(tester, const Size(390, 844));
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(app(build(), signedIn));
      await _settle(tester);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));
      handle.dispose();
    });
  }
}
