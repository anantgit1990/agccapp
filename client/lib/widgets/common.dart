import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../api/api_client.dart';
import '../config.dart';
import '../l10n/app_localizations.dart';
import '../theme.dart';

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(2, 20, 2, 10),
    child: Row(
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: AppColors.navyDark,
            ),
          ),
        ),
        ?trailing,
      ],
    ),
  );
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
    child: Column(
      children: [
        Icon(icon, size: 40, color: Colors.black26),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppColors.muted),
        ),
        if (action != null) ...[const SizedBox(height: 12), action!],
      ],
    ),
  );
}

class ErrorRetry extends StatelessWidget {
  const ErrorRetry({super.key, required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => ListView(
    // A scrollable keeps pull-to-refresh working on the error state.
    padding: const EdgeInsets.all(32),
    children: [
      const Icon(Icons.cloud_off_rounded, size: 44, color: Colors.black38),
      const SizedBox(height: 12),
      Text(message, textAlign: TextAlign.center),
      const SizedBox(height: 16),
      Center(
        child: OutlinedButton(
          onPressed: onRetry,
          child: Text(AppLocalizations.of(context).tryAgain),
        ),
      ),
    ],
  );
}

/// Loads data and shows a spinner, an error with retry, or the content.
/// Pull-to-refresh calls [onRefresh] when given.
class FutureView<T> extends StatelessWidget {
  const FutureView({
    super.key,
    required this.future,
    required this.builder,
    required this.onRetry,
    this.onRefresh,
  });

  final Future<T> future;
  final Widget Function(BuildContext context, T data) builder;
  final VoidCallback onRetry;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final body = FutureBuilder<T>(
      future: future,
      builder: (context, snap) {
        if (snap.hasError) {
          return ErrorRetry(message: snap.error.toString(), onRetry: onRetry);
        }
        // A nullable T may complete with null; that is data, not loading.
        if (!snap.hasData && snap.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        return builder(context, snap.data as T);
      },
    );
    return onRefresh == null
        ? body
        : RefreshIndicator(onRefresh: onRefresh!, child: body);
  }
}

/// Limits content width on tablets and desktop.
class PageWidth extends StatelessWidget {
  const PageWidth({super.key, required this.child, this.maxWidth = 640});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => Center(
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: child,
    ),
  );
}

/// Label on the left, value on the right. Pages that need copyable values wrap their
/// content in a SelectionArea rather than making each value its own tap target.
class InfoRow extends StatelessWidget {
  const InfoRow(this.label, this.value, {super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 4,
          child: Text(label, style: const TextStyle(color: AppColors.muted)),
        ),
        Expanded(
          flex: 5,
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    ),
  );
}

/// Primary button with a spinner while [busy].
class BusyButton extends StatelessWidget {
  const BusyButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.style,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final ButtonStyle? style;

  @override
  Widget build(BuildContext context) => FilledButton(
    style: style,
    onPressed: busy ? null : onPressed,
    child: busy
        ? const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Text(label),
  );
}

void showSnack(BuildContext context, String message) =>
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));

/// Opens a document fetched from [path]: images in the app, PDFs in the system viewer.
Future<void> openDocument(
  BuildContext context,
  String path,
  String filename,
  String mimeType,
) async {
  final api = context.read<ApiClient>();
  final l = AppLocalizations.of(context);
  try {
    final bytes = await api.getBytes(path);
    if (!context.mounted) return;
    if (mimeType.startsWith('image/')) {
      await Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => _ImageViewer(filename, bytes)));
      return;
    }
    final dir = await getTemporaryDirectory();
    final file = File(
      '${dir.path}${Platform.pathSeparator}${DateTime.now().millisecondsSinceEpoch}_$filename',
    );
    await file.writeAsBytes(bytes, flush: true);
    // Opens in the system PDF viewer on desktop. Mobile platforms may refuse file:// links.
    var opened = false;
    try {
      opened = await launchUrl(Uri.file(file.path));
    } on Exception {
      opened = false;
    }
    if (!opened && context.mounted) showSnack(context, l.cannotOpenFile);
  } on ApiException catch (e) {
    if (context.mounted) showSnack(context, e.message);
  }
}

class _ImageViewer extends StatelessWidget {
  const _ImageViewer(this.filename, this.bytes);

  final String filename;
  final Uint8List bytes;

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: Colors.black,
    appBar: AppBar(
      backgroundColor: Colors.black,
      foregroundColor: Colors.white,
      title: Text(filename),
    ),
    body: InteractiveViewer(
      maxScale: 5,
      child: Center(child: Image.memory(bytes)),
    ),
  );
}

/// "Talk to us": call or email the AG Capital Connect team.
Future<void> showTalkToUs(BuildContext context) {
  final l = AppLocalizations.of(context);
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l.talkToUs,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 4),
            Text(
              l.talkToUsBody,
              style: const TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 12),
            ListTile(
              leading: const Icon(Icons.call_outlined),
              title: Text(AppConfig.supportPhone),
              subtitle: Text(l.callUs),
              onTap: () => launchUrl(
                Uri(
                  scheme: 'tel',
                  path: AppConfig.supportPhone.replaceAll(' ', ''),
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.mail_outline),
              title: Text(AppConfig.supportEmail),
              subtitle: Text(l.emailUs),
              onTap: () => launchUrl(
                Uri(scheme: 'mailto', path: AppConfig.supportEmail),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
