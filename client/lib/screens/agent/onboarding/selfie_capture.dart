import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';

/// Selfie box with preview and retake, as a form field so the form can require it.
///
/// This captures a photo for staff to compare against the agent. It is not an automated
/// liveness check; that needs a face-match / liveness provider on the backend.
class SelfieFormField extends FormField<Uint8List> {
  SelfieFormField({
    super.key,
    super.initialValue,
    super.onSaved,
    super.validator,
    required ValueChanged<Uint8List?> onChanged,
  }) : super(
         builder: (field) {
           final context = field.context;
           final l = AppLocalizations.of(context);
           final scheme = Theme.of(context).colorScheme;
           final photo = field.value;

           Future<void> capture() async {
             final bytes = await Navigator.of(context).push<Uint8List>(
               MaterialPageRoute(
                 builder: (_) => CameraCaptureScreen(
                   title: l.selfieTitle,
                   preferFront: true,
                   faceGuide: true,
                 ),
                 fullscreenDialog: true,
               ),
             );
             if (bytes != null) {
               field.didChange(bytes);
               onChanged(bytes);
             }
           }

           return Column(
             crossAxisAlignment: CrossAxisAlignment.start,
             children: [
               Text(
                 l.selfieTitle,
                 style: const TextStyle(fontWeight: FontWeight.w600),
               ),
               const SizedBox(height: 4),
               Text(
                 l.selfieHint,
                 style: const TextStyle(fontSize: 12.5, color: Colors.black54),
               ),
               const SizedBox(height: 10),
               Row(
                 children: [
                   Container(
                     width: 110,
                     height: 130,
                     clipBehavior: Clip.antiAlias,
                     decoration: BoxDecoration(
                       color: const Color(0xFFF1EFF5),
                       borderRadius: BorderRadius.circular(14),
                       border: Border.all(
                         color: field.hasError ? scheme.error : Colors.black12,
                         width: field.hasError ? 1.6 : 1,
                       ),
                     ),
                     child: photo == null
                         ? const Icon(
                             Icons.face_retouching_natural,
                             size: 44,
                             color: Colors.black38,
                           )
                         : Image.memory(photo, fit: BoxFit.cover),
                   ),
                   const SizedBox(width: 14),
                   Expanded(
                     child: photo == null
                         ? FilledButton.tonalIcon(
                             onPressed: capture,
                             icon: const Icon(
                               Icons.photo_camera_front_outlined,
                             ),
                             label: Text(l.takeSelfie),
                           )
                         : OutlinedButton.icon(
                             onPressed: capture,
                             icon: const Icon(Icons.refresh),
                             label: Text(l.retake),
                           ),
                   ),
                 ],
               ),
               if (field.hasError)
                 Padding(
                   padding: const EdgeInsets.only(top: 6, left: 4),
                   child: Text(
                     field.errorText!,
                     style: TextStyle(color: scheme.error, fontSize: 12),
                   ),
                 ),
             ],
           );
         },
       );
}

/// Full-screen camera capture. Pops with the JPEG bytes once the user accepts the photo.
/// Used for the agent selfie (front camera, face guide) and customer document photos.
class CameraCaptureScreen extends StatefulWidget {
  const CameraCaptureScreen({
    super.key,
    required this.title,
    this.preferFront = false,
    this.faceGuide = false,
  });

  final String title;
  final bool preferFront;
  final bool faceGuide;

  @override
  State<CameraCaptureScreen> createState() => _CameraCaptureScreenState();
}

class _CameraCaptureScreenState extends State<CameraCaptureScreen> {
  CameraController? _controller;
  Uint8List? _photo;
  String? _error;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      final cameras = await availableCameras();
      if (cameras.isEmpty) throw CameraException('none', 'No camera');
      final camera = cameras.firstWhere(
        (c) =>
            c.lensDirection ==
            (widget.preferFront
                ? CameraLensDirection.front
                : CameraLensDirection.back),
        orElse: () => cameras.first,
      );
      final controller = CameraController(
        camera,
        ResolutionPreset.medium,
        enableAudio: false,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() => _controller = controller);
    } on CameraException {
      // No camera, or permission denied: show the generic message.
      if (mounted) setState(() => _error = '');
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _capture() async {
    final controller = _controller;
    if (controller == null || _busy) return;
    setState(() => _busy = true);
    try {
      final file = await controller.takePicture();
      final bytes = await file.readAsBytes();
      if (mounted) setState(() => _photo = bytes);
    } on CameraException catch (e) {
      if (mounted) setState(() => _error = e.description);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final controller = _controller;

    Widget body;
    if (_error != null) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.no_photography_outlined,
                size: 48,
                color: Colors.white70,
              ),
              const SizedBox(height: 12),
              Text(
                _error!.isEmpty ? l.cameraUnavailable : _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white),
              ),
            ],
          ),
        ),
      );
    } else if (_photo != null) {
      body = Center(child: Image.memory(_photo!, fit: BoxFit.contain));
    } else if (controller == null) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      body = Center(
        child: AspectRatio(
          aspectRatio: MediaQuery.orientationOf(context) == Orientation.portrait
              ? 1 / controller.value.aspectRatio
              : controller.value.aspectRatio,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CameraPreview(controller),
              // Oval guide for framing the face.
              if (widget.faceGuide)
                IgnorePointer(
                  child: Center(
                    child: FractionallySizedBox(
                      widthFactor: 0.62,
                      heightFactor: 0.62,
                      child: DecoratedBox(
                        decoration: ShapeDecoration(
                          shape: const OvalBorder(
                            side: BorderSide(color: Colors.white, width: 3),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(widget.title),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(child: body),
            Padding(
              padding: const EdgeInsets.all(20),
              child: _photo != null
                  ? Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: Colors.white54),
                              minimumSize: const Size.fromHeight(50),
                            ),
                            onPressed: () => setState(() => _photo = null),
                            child: Text(l.retake),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton(
                            onPressed: () => Navigator.pop(context, _photo),
                            child: Text(l.usePhoto),
                          ),
                        ),
                      ],
                    )
                  : Semantics(
                      button: true,
                      label: l.capture,
                      child: GestureDetector(
                        onTap: controller == null || _busy ? null : _capture,
                        child: Container(
                          width: 74,
                          height: 74,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 4),
                          ),
                          padding: const EdgeInsets.all(5),
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: controller == null
                                  ? Colors.white24
                                  : Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
