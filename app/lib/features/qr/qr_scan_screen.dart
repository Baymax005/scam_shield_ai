import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/theme/ui.dart';
import '../../services/analysis_service.dart';
import '../../services/scan_store.dart';
import '../result/result_screen.dart';

/// Scans a QR code safely without opening links automatically.
/// If [analyzeDirectly] is true, runs ScamShield analysis and pushes [ResultScreen];
/// otherwise pops and returns the decoded QR text to the caller.
class QrScanScreen extends StatefulWidget {
  final bool analyzeDirectly;
  const QrScanScreen({super.key, this.analyzeDirectly = false});

  @override
  State<QrScanScreen> createState() => _QrScanScreenState();
}

class _QrScanScreenState extends State<QrScanScreen> {
  final MobileScannerController _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
  );
  bool _handled = false;
  bool _analyzing = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleDecoded(String raw) async {
    final text = raw.trim();
    if (_handled || text.isEmpty) return;
    _handled = true;

    if (!widget.analyzeDirectly) {
      if (mounted) Navigator.of(context).pop(text);
      return;
    }

    setState(() => _analyzing = true);
    try {
      await _controller.stop();
    } catch (_) {}

    try {
      final result = await AnalysisService.analyze(text);
      await ScanStore.instance.add(result);
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => ResultScreen(result: result)),
      );
    } catch (_) {
      if (!mounted) return;
      _handled = false;
      setState(() => _analyzing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not analyze QR code. Try again.')),
      );
      try {
        await _controller.start();
      } catch (_) {}
    }
  }

  void _onDetect(BarcodeCapture capture) {
    for (final barcode in capture.barcodes) {
      final raw = barcode.rawValue;
      if (raw != null && raw.trim().isNotEmpty) {
        _handleDecoded(raw);
        return;
      }
    }
  }

  Future<void> _scanFromGallery() async {
    if (_handled) return;
    try {
      final file = await ImagePicker().pickImage(source: ImageSource.gallery);
      if (file == null || !mounted) return;
      final capture = await _controller.analyzeImage(file.path);
      final raw = capture?.barcodes
          .map((b) => b.rawValue)
          .whereType<String>()
          .firstWhere((s) => s.trim().isNotEmpty, orElse: () => '');
      if (raw == null || raw.isEmpty) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('No QR code found in this image.')),
          );
        }
        return;
      }
      await _handleDecoded(raw);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Could not read a QR code from that image.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: const Text(
          'Scan QR Code',
          style: TextStyle(color: Colors.white),
        ),
        actions: [
          if (!kIsWeb)
            IconButton(
              tooltip: 'Scan QR from gallery',
              icon: const Icon(Icons.photo_library_outlined),
              onPressed: _analyzing ? null : _scanFromGallery,
            ),
          IconButton(
            tooltip: 'Toggle flash',
            icon: const Icon(Icons.flash_on_outlined),
            onPressed: _analyzing
                ? null
                : () async {
                    try {
                      await _controller.toggleTorch();
                    } catch (_) {}
                  },
          ),
          IconButton(
            tooltip: 'Switch camera',
            icon: const Icon(Icons.cameraswitch_outlined),
            onPressed: _analyzing
                ? null
                : () async {
                    try {
                      await _controller.switchCamera();
                    } catch (_) {}
                  },
          ),
        ],
      ),
      body: Stack(
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: (context, error) => Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.videocam_off_outlined,
                      size: 56,
                      color: Colors.white70,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Camera unavailable',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      error.errorDetails?.message ??
                          'Allow camera access or attach a camera to scan QR codes.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white70),
                    ),
                    const SizedBox(height: 20),
                    if (!kIsWeb) ...[
                      FilledButton.icon(
                        onPressed: _scanFromGallery,
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Pick QR from gallery'),
                      ),
                      const SizedBox(height: 10),
                    ],
                    OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: const BorderSide(color: Colors.white54),
                      ),
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Paste QR link manually'),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Center viewfinder cutout guide
          IgnorePointer(
            child: Center(
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white, width: 2.5),
                ),
              ),
            ),
          ),

          // Top safety notice
          Positioned(
            left: 16,
            right: 16,
            top: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.black.withAlpha(185),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.white24),
              ),
              child: const Row(
                children: [
                  Icon(Icons.shield_outlined, color: UI.safe, size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Links are checked by AI — never opened automatically.',
                      style: TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (_analyzing)
            Container(
              color: Colors.black.withAlpha(180),
              child: const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: Colors.white),
                    SizedBox(height: 14),
                    Text(
                      'Checking QR content...',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
