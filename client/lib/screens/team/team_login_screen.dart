import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../l10n/app_localizations.dart';
import '../../state/auth_state.dart';
import '../../theme.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import '../agent/language_sheet.dart';
import '../../widgets/responsive.dart';

/// Team screen 13: sign in with work email or mobile number and password.
/// The team role (sales, credit, ...) comes from the account, so it is not picked here.
class TeamLoginScreen extends StatefulWidget {
  const TeamLoginScreen({super.key});

  @override
  State<TeamLoginScreen> createState() => _TeamLoginScreenState();
}

class _TeamLoginScreenState extends State<TeamLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  bool _obscure = true;
  String? _error;

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<AuthState>().staffLogin(
        _identifier.text.trim(),
        _password.text,
      );
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return Scaffold(
      body: NavyBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        IconButton(
                          tooltip: MaterialLocalizations.of(context)
                              .backButtonTooltip,
                          color: Colors.white,
                          icon: const Icon(Icons.arrow_back),
                          onPressed: () => Navigator.pop(context),
                        ),
                        const Spacer(),
                        // Shrinks to the card's width rather than the screen's.
                        Flexible(
                          child: LanguageButton(
                            label: l.changeLanguage,
                            color: Colors.white,
                            onPressed: () => showLanguageSheet(context),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Center(child: AgLogo(size: 60)),
                    const SizedBox(height: 26),
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Form(
                          key: _formKey,
                          child: AutofillGroup(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  l.teamLogin,
                                  style: const TextStyle(
                                    fontSize: 21,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.navyDark,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                TextFormField(
                                  controller: _identifier,
                                  textInputAction: TextInputAction.next,
                                  enabled: !_busy,
                                  keyboardType: TextInputType.emailAddress,
                                  autofillHints: const [AutofillHints.username],
                                  decoration: InputDecoration(
                                    labelText: l.mobileOrEmail,
                                  ),
                                  validator: (v) => (v ?? '').trim().length < 3
                                      ? l.requiredField
                                      : null,
                                ),
                                const SizedBox(height: 14),
                                TextFormField(
                                  controller: _password,
                                  enabled: !_busy,
                                  obscureText: _obscure,
                                  autofillHints: const [AutofillHints.password],
                                  decoration: InputDecoration(
                                    labelText: l.password,
                                    suffixIcon: IconButton(
                                      tooltip: _obscure
                                          ? l.showPassword
                                          : l.hidePassword,
                                      icon: Icon(
                                        _obscure
                                            ? Icons.visibility
                                            : Icons.visibility_off,
                                      ),
                                      onPressed: () =>
                                          setState(() => _obscure = !_obscure),
                                    ),
                                  ),
                                  validator: (v) => (v ?? '').isEmpty
                                      ? l.requiredField
                                      : null,
                                  onFieldSubmitted: (_) => _submit(),
                                ),
                                if (_error != null) ...[
                                  const SizedBox(height: 12),
                                  Text(
                                    _error!,
                                    style: TextStyle(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .error,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 20),
                                BusyButton(
                                  label: l.login,
                                  busy: _busy,
                                  onPressed: _submit,
                                  style: goldButtonStyle,
                                ),
                                const SizedBox(height: 6),
                                TextButton(
                                  onPressed: () => showDialog<void>(
                                    context: context,
                                    builder: (context) => AlertDialog(
                                      title: Text(l.forgotPassword),
                                      content: Text(l.forgotPasswordBody),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(context),
                                          child: Text(l.okGotIt),
                                        ),
                                      ],
                                    ),
                                  ),
                                  child: Text(l.forgotPassword),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      l.teamRoleNote,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
