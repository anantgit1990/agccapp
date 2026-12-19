import 'dart:async';

import 'package:flutter/material.dart';

import '../api/api_client.dart';
import '../l10n/app_localizations.dart';
import 'pin_input.dart';

/// Bottom sheet for entering a 6-digit OTP. Verifies automatically once all digits are in.
/// Returns what [onVerify] returned, or null if the sheet was dismissed.
Future<T?> showOtpSheet<T>(
  BuildContext context, {
  required String destination,
  required Future<T> Function(String code) onVerify,
  required Future<void> Function() onResend,
  String? note,
  int resendSeconds = 30,
}) {
  return showModalBottomSheet<T>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _OtpSheet<T>(
      destination: destination,
      onVerify: onVerify,
      onResend: onResend,
      note: note,
      resendSeconds: resendSeconds,
    ),
  );
}

class _OtpSheet<T> extends StatefulWidget {
  const _OtpSheet({
    required this.destination,
    required this.onVerify,
    required this.onResend,
    required this.note,
    required this.resendSeconds,
  });

  final String destination;
  final Future<T> Function(String code) onVerify;
  final Future<void> Function() onResend;
  final String? note;
  final int resendSeconds;

  @override
  State<_OtpSheet<T>> createState() => _OtpSheetState<T>();
}

class _OtpSheetState<T> extends State<_OtpSheet<T>> {
  final _code = TextEditingController();
  bool _busy = false;
  String? _error;
  late int _resendIn = widget.resendSeconds;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _code.dispose();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    _resendIn = widget.resendSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) return t.cancel();
      setState(() => _resendIn--);
      if (_resendIn <= 0) t.cancel();
    });
  }

  Future<void> _verify(String code) async {
    if (_busy || code.length != 6) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await widget.onVerify(code);
      // Signing in may already have closed this sheet (the app returns to its root).
      if (!mounted) return;
      if (ModalRoute.of(context)?.isCurrent ?? false) {
        Navigator.of(context).pop(result);
      }
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _error = e.message);
        _code.clear();
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _resend() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.onResend();
      _code.clear();
      _startTimer();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).otpResent)),
        );
      }
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SafeArea(
        top: false,
        // Scrolls in landscape, with the keyboard up, or with large text.
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l.otpTitle,
                textAlign: TextAlign.center,
                style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 8),
              Text(
                l.otpSentTo(widget.destination),
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.black54),
              ),
              const SizedBox(height: 20),
              PinInput(
                controller: _code,
                enabled: !_busy,
                hasError: _error != null,
                onCompleted: _verify,
              ),
              if (_error != null) ...[
                const SizedBox(height: 10),
                Text(
                  _error!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              if (widget.note != null) ...[
                const SizedBox(height: 12),
                Text(
                  widget.note!,
                  textAlign: TextAlign.center,
                  style: text.bodySmall?.copyWith(color: Colors.black54),
                ),
              ],
              const SizedBox(height: 8),
              Center(
                child: TextButton(
                  onPressed: _busy || _resendIn > 0 ? null : _resend,
                  child: Text(
                    _resendIn > 0 ? l.resendIn(_resendIn) : l.resendOtp,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              FilledButton(
                onPressed: _busy || _code.text.length != 6
                    ? null
                    : () => _verify(_code.text),
                child: _busy
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(l.verify),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
