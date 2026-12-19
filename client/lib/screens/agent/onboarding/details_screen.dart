import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../api/api_client.dart';
import '../../../l10n/app_localizations.dart';
import '../../../models/kyc.dart';
import '../../../state/locale_state.dart';
import 'onboarding_form.dart';
import 'sections.dart';
import 'success_screen.dart';
import '../../../widgets/responsive.dart';

/// Screen 5: the multi-section empanelment form.
class DetailsScreen extends StatefulWidget {
  const DetailsScreen({super.key, required this.kyc});

  final KycDetails kyc;

  @override
  State<DetailsScreen> createState() => _DetailsScreenState();
}

class _DetailsScreenState extends State<DetailsScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _form = OnboardingForm(widget.kyc);
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _form.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    _form.serverErrors.clear();
    if (!_formKey.currentState!.validate()) {
      _showFieldErrors();
      return;
    }
    _formKey.currentState!.save();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final data = await context.read<ApiClient>().postMultipart(
        '/api/agent/onboarding',
        fields: {
          'data': _form.toJson(language: context.read<LocaleState>().code),
        },
        files: {'selfie': (bytes: _form.selfie!, filename: 'selfie.jpg')},
      );
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => SuccessScreen(connectorCode: data['connector_code']),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      final onFields = {
        for (final entry in e.fieldErrors.entries)
          if (OnboardingForm.fieldKeys.contains(entry.key))
            entry.key: entry.value,
      };
      final elsewhere = [
        for (final entry in e.fieldErrors.entries)
          if (!OnboardingForm.fieldKeys.contains(entry.key)) entry.value,
      ];
      // Errors that belong to a field are shown on it; anything else goes above the button.
      setState(() {
        _error = elsewhere.isNotEmpty
            ? elsewhere.join('\n')
            : (onFields.isEmpty ? e.message : null);
      });
      if (onFields.isNotEmpty) {
        _form.serverErrors.addAll(onFields);
        _formKey.currentState!.validate();
        _showFieldErrors();
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Snackbar, then scroll so the first field with an error is in view.
  void _showFieldErrors() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context).fixErrors)),
    );
    FormFieldState<dynamic>? first;
    void visit(Element element) {
      if (first != null) return;
      if (element is StatefulElement) {
        final state = element.state;
        if (state is FormFieldState && state.hasError) {
          first = state;
          return;
        }
      }
      element.visitChildren(visit);
    }

    (_formKey.currentContext! as Element).visitChildren(visit);
    final target = first;
    if (target != null) {
      Scrollable.ensureVisible(
        target.context,
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOut,
        alignment: 0.2,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return BrandSplit(
      headline: AppLocalizations.of(context).tagline,
      child: Scaffold(
        appBar: AppBar(title: Text(l.empanelmentTitle)),
        body: SafeArea(
          child: Form(
            key: _formKey,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                // Not a ListView: that unloads off-screen fields, and Form.validate() then
                // skips them, letting an incomplete form through.
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AadhaarDetailsSection(form: _form),
                      ProfessionalSection(form: _form),
                      PanSection(form: _form),
                      EntitySection(form: _form),
                      BankSection(form: _form),
                      SourcingSection(form: _form),
                      if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            _error!,
                            style: TextStyle(
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      FilledButton(
                        onPressed: _busy ? null : _submit,
                        child: _busy
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(l.agreeAndSubmit),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
