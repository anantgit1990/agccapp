import 'package:agcc_loans/api/api_client.dart';
import 'package:agcc_loans/l10n/app_localizations.dart';
import 'package:agcc_loans/screens/team/agents_tab.dart';
import 'package:agcc_loans/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:provider/provider.dart';

const _agents = '''[
  {"id": "a1", "role": "agent", "phone": "+919000000001", "email": null, "full_name": "Ravi Kumar",
   "status": "pending", "staff_role": null, "created_at": "2026-10-16T10:00:00Z"},
  {"id": "a2", "role": "agent", "phone": "+919000000002", "email": null, "full_name": "Sita Devi",
   "status": "active", "staff_role": null, "created_at": "2026-10-15T10:00:00Z"}
]''';

void main() {
  testWidgets('agents tab lays out approve and suspend buttons', (tester) async {
    FlutterSecureStorage.setMockInitialValues({});
    final api = http.runWithClient(
      () => ApiClient(TokenStorage()),
      () => MockClient((_) async => http.Response(_agents, 200, headers: {'content-type': 'application/json'})),
    );
    await tester.pumpWidget(Provider<ApiClient>.value(
      value: api,
      child: MaterialApp(
        theme: buildTheme(),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(body: AgentsTab()),
      ),
    ));
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Ravi Kumar'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Approve'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Suspend'), findsOneWidget);
  });
}
