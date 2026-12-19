import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../l10n/app_localizations.dart';
import '../../models/case.dart';
import '../../widgets/common.dart';

/// Base for team screens that show one case and change it. Loads the case, and replaces it
/// with what each action returns (every team action responds with the updated case).
abstract class CaseScreenState<T extends StatefulWidget> extends State<T> {
  String get caseId;

  late Future<CaseDetail> future = load();
  CaseDetail? current;
  bool busy = false;

  Future<CaseDetail> load() async {
    final c = CaseDetail.fromJson(
      await context.read<ApiClient>().get('/api/team/cases/$caseId'),
    );
    if (mounted) setState(() => current = c);
    return c;
  }

  /// Hook for screens that need to tell others the case changed.
  void onCaseChanged() {}

  Future<void> reload() async {
    setState(() { future = load(); });
    try {
      await future;
    } catch (_) {}
  }

  /// Runs [request]; on success shows the returned case (and [success] as a snackbar).
  Future<bool> act(
    Future<dynamic> Function(ApiClient api) request, {
    String? success,
  }) async {
    setState(() => busy = true);
    try {
      final data = await request(context.read<ApiClient>());
      if (!mounted) return true;
      if (data is Map<String, dynamic> && data.containsKey('events')) {
        final c = CaseDetail.fromJson(data);
        setState(() {
          current = c;
          future = Future.value(c);
        });
      } else {
        await reload();
      }
      if (success != null && mounted) showSnack(context, success);
      onCaseChanged();
      return true;
    } on ApiException catch (e) {
      if (mounted) showSnack(context, e.message);
      return false;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }
}

/// Asks for a note. [required] notes cannot be empty. Returns null if cancelled.
Future<String?> askNote(
  BuildContext context, {
  required String title,
  required String label,
  bool required = false,
}) => showDialog<String>(
  context: context,
  builder: (_) => _NoteDialog(title: title, label: label, required: required),
);

class _NoteDialog extends StatefulWidget {
  const _NoteDialog({
    required this.title,
    required this.label,
    required this.required,
  });

  final String title;
  final String label;
  final bool required;

  @override
  State<_NoteDialog> createState() => _NoteDialogState();
}

class _NoteDialogState extends State<_NoteDialog> {
  final _note = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _note,
        autofocus: true,
        maxLines: 3,
        decoration: InputDecoration(labelText: widget.label, errorText: _error),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l.cancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(minimumSize: const Size(88, 44)),
          onPressed: () {
            if (widget.required && _note.text.trim().isEmpty) {
              setState(() => _error = l.requiredField);
              return;
            }
            Navigator.pop(context, _note.text.trim());
          },
          child: Text(l.confirm),
        ),
      ],
    );
  }
}
