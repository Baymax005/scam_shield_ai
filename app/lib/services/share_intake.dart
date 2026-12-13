import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';

import 'ocr_service.dart';

/// Receives messages/screenshots shared INTO the app from WhatsApp, SMS, etc.
/// Android only (does nothing on Chrome). The Check screen listens to
/// [incomingText] and analyzes automatically.
class ShareIntake {
  ShareIntake._();

  static final ValueNotifier<String?> incomingText = ValueNotifier<String?>(
    null,
  );
  static final ValueNotifier<String?> notice = ValueNotifier<String?>(null);
  static StreamSubscription<List<SharedMediaFile>>? _sub;

  static bool get supported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static Future<void> start(VoidCallback onShared) async {
    if (!supported) return;
    try {
      final initial = await ReceiveSharingIntent.instance.getInitialMedia();
      if (initial.isNotEmpty) {
        await _handle(initial, onShared);
        ReceiveSharingIntent.instance.reset();
      }
      _sub = ReceiveSharingIntent.instance.getMediaStream().listen((
        files,
      ) async {
        await _handle(files, onShared);
        ReceiveSharingIntent.instance.reset();
      }, onError: (_) {});
    } catch (_) {}
  }

  static Future<void> _handle(
    List<SharedMediaFile> files,
    VoidCallback onShared,
  ) async {
    for (final f in files) {
      if (f.type == SharedMediaType.text || f.type == SharedMediaType.url) {
        incomingText.value = f.path; // for text shares, path holds the text
        onShared();
        return;
      }
      if (f.type == SharedMediaType.image) {
        onShared();
        try {
          final xf = XFile(f.path);
          final text = await OcrService.extractTextFromFile(
            f.path,
            await xf.readAsBytes(),
            xf.name,
          );
          if (text.trim().isEmpty) {
            notice.value = 'No readable text found in the shared image.';
          } else {
            incomingText.value = text;
          }
        } on OcrException catch (e) {
          notice.value = e.message;
        } catch (_) {
          notice.value = 'Could not read the shared image.';
        }
        return;
      }
    }
  }

  static void dispose() {
    _sub?.cancel();
    _sub = null;
  }
}
