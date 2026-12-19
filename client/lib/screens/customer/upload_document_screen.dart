import 'dart:typed_data';

import 'package:file_selector/file_selector.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../api/api_client.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../theme.dart';
import '../../utils/format.dart';
import '../../widgets/common.dart';
import '../agent/onboarding/selfie_capture.dart';

const _maxBytes = 10 * 1024 * 1024;

/// Customer screen 9: take a photo or pick a file, preview, then upload. Pops with true on upload.
class UploadDocumentScreen extends StatefulWidget {
  const UploadDocumentScreen({super.key, required this.docType});

  final String docType;

  @override
  State<UploadDocumentScreen> createState() => _UploadDocumentScreenState();
}

class _UploadDocumentScreenState extends State<UploadDocumentScreen> {
  Uint8List? _bytes;
  String? _filename;
  bool _busy = false;
  String? _error;

  bool get _isImage =>
      _filename != null && !_filename!.toLowerCase().endsWith('.pdf');

  void _accept(Uint8List bytes, String filename) {
    final l = AppLocalizations.of(context);
    setState(() {
      if (bytes.length > _maxBytes) {
        _error = l.fileTooLarge;
        _bytes = _filename = null;
      } else {
        _error = null;
        _bytes = bytes;
        _filename = filename;
      }
    });
  }

  Future<void> _takePhoto() async {
    final bytes = await Navigator.of(context).push<Uint8List>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => CameraCaptureScreen(
          title: AppLocalizations.of(context).docType(widget.docType),
        ),
      ),
    );
    if (bytes != null && mounted) _accept(bytes, '${widget.docType}.jpg');
  }

  Future<void> _pickFile() async {
    const group = XTypeGroup(
      label: 'Documents',
      extensions: ['pdf', 'jpg', 'jpeg', 'png'],
      mimeTypes: ['application/pdf', 'image/jpeg', 'image/png'],
      uniformTypeIdentifiers: ['com.adobe.pdf', 'public.jpeg', 'public.png'],
    );
    final file = await openFile(acceptedTypeGroups: const [group]);
    if (file == null || !mounted) return;
    _accept(await file.readAsBytes(), file.name);
  }

  Future<void> _upload() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.read<ApiClient>().postMultipart(
        '/api/customer/documents',
        fields: {'doc_type': widget.docType},
        files: {'file': (bytes: _bytes!, filename: _filename!)},
      );
      if (mounted) Navigator.of(context).pop(true);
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
      appBar: AppBar(title: Text(l.uploadDocument)),
      body: SafeArea(
        child: PageWidth(
          maxWidth: 520,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Row(
                children: [
                  CircleAvatar(
                    backgroundColor: AppColors.goldLight,
                    foregroundColor: AppColors.navy,
                    child: Icon(docIcon(widget.docType)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l.docType(widget.docType),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          l.docHint(widget.docType),
                          style: const TextStyle(color: AppColors.muted),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              if (_bytes == null) ...[
                _OptionTile(
                  icon: Icons.photo_camera_outlined,
                  label: l.takePhoto,
                  onTap: _busy ? null : _takePhoto,
                ),
                const SizedBox(height: 10),
                _OptionTile(
                  icon: Icons.upload_file_outlined,
                  label: l.uploadFile,
                  onTap: _busy ? null : _pickFile,
                ),
                const SizedBox(height: 10),
                Text(
                  l.supportedFormats,
                  style: const TextStyle(
                    color: AppColors.muted,
                    fontSize: 12.5,
                  ),
                ),
              ] else ...[
                Card(
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      if (_isImage)
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxHeight: 280),
                          child: Image.memory(
                            _bytes!,
                            fit: BoxFit.contain,
                            width: double.infinity,
                          ),
                        )
                      else
                        const Padding(
                          padding: EdgeInsets.all(28),
                          child: Icon(
                            Icons.picture_as_pdf_outlined,
                            size: 56,
                            color: AppColors.danger,
                          ),
                        ),
                      ListTile(
                        title: Text(
                          _filename!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(fileSize(_bytes!.length)),
                        trailing: TextButton(
                          onPressed: _busy
                              ? null
                              : () => setState(() => _bytes = _filename = null),
                          child: Text(l.change),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                BusyButton(label: l.upload, busy: _busy, onPressed: _upload),
              ],
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.successBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.verified_user_outlined,
                      color: AppColors.success,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        l.documentsSecure,
                        style: const TextStyle(color: AppColors.success),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      leading: Icon(icon, color: AppColors.navy),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    ),
  );
}
