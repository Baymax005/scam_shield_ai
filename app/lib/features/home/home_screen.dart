import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/theme/app_colors.dart';
import '../../services/analysis_service.dart';
import '../../services/ocr_service.dart';
import '../../services/scan_store.dart';
import '../../services/share_intake.dart';
import '../result/result_screen.dart';

/// Screen 1: Home / Quick Check.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const int _maxChars = 2000;

  final _controller = TextEditingController();
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() => setState(() {}));
    ShareIntake.incomingText.addListener(_onSharedText);
    ShareIntake.notice.addListener(_onShareNotice);
    // A share can arrive before this screen exists (app opened from WhatsApp).
    WidgetsBinding.instance.addPostFrameCallback((_) => _onSharedText());
  }

  @override
  void dispose() {
    ShareIntake.incomingText.removeListener(_onSharedText);
    ShareIntake.notice.removeListener(_onShareNotice);
    _controller.dispose();
    super.dispose();
  }

  bool get _canAnalyze => _controller.text.trim().isNotEmpty && !_loading;

  void _snack(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (text == null || text.isEmpty) {
      _snack('Clipboard is empty');
      return;
    }
    _controller.text = text.length > _maxChars
        ? text.substring(0, _maxChars)
        : text;
  }

  void _setText(String text) {
    _controller.text = text.length > _maxChars
        ? text.substring(0, _maxChars)
        : text;
  }

  /// Message or screenshot shared from WhatsApp: fill the box and check it.
  void _onSharedText() {
    final t = ShareIntake.incomingText.value;
    if (t == null || !mounted) return;
    ShareIntake.incomingText.value = null;
    if (_loading || t.trim().isEmpty) return;
    _setText(t.trim());
    _analyze();
  }

  void _onShareNotice() {
    final n = ShareIntake.notice.value;
    if (n == null || !mounted) return;
    ShareIntake.notice.value = null;
    _snack(n);
  }

  Future<void> _analyze() async {
    setState(() => _loading = true);
    try {
      // Runs the rule engine on the device. Later: try the FastAPI backend
      // first and fall back to this when offline.
      final result = await AnalysisService.analyze(_controller.text.trim());
      await ScanStore.instance.add(result);
      if (!mounted) return;
      await Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => ResultScreen(result: result)));
    } catch (e) {
      if (mounted) _snack("Couldn't analyze. Try again.");
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _uploadScreenshot() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera_outlined),
              title: const Text('Take Photo (Camera)'),
              subtitle: const Text('Point at a message or letter'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose from Gallery'),
              subtitle: const Text('Pick a saved screenshot'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;

    try {
      final file = await ImagePicker().pickImage(
        source: source,
        maxWidth: 2000,
        imageQuality: 90,
      );
      if (file == null) return; // user cancelled
      setState(() => _loading = true);
      _snack('Reading text from image...');
      final text = await OcrService.extractTextFromFile(
        file.path,
        await file.readAsBytes(),
        file.name,
      );
      if (!mounted) return;
      if (text.trim().isEmpty) {
        _snack('No readable text found in this image.');
        return;
      }
      _setText(text.trim());
      _snack('Text extracted. Check it looks right, then tap Analyze Now.');
    } on OcrException catch (e) {
      if (mounted) _snack(e.message);
    } catch (_) {
      if (mounted) _snack('Could not open the image.');
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.shield, color: AppColors.primary),
            SizedBox(width: 8),
            Text('ScamShield AI'),
          ],
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Got a suspicious message?',
                style: textTheme.headlineSmall?.copyWith(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Paste it below to check.',
                style: textTheme.bodyLarge?.copyWith(
                  fontSize: 16,
                  color: AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _controller,
                minLines: 6,
                maxLines: 8,
                maxLength: _maxChars,
                enabled: !_loading,
                style: const TextStyle(fontSize: 16),
                decoration: InputDecoration(
                  hintText: 'Paste a message or link here...',
                  counterText:
                      '${_controller.text.length} / $_maxChars characters',
                ),
              ),
              Row(
                children: [
                  TextButton.icon(
                    onPressed: _loading ? null : _paste,
                    icon: const Icon(Icons.content_paste),
                    label: const Text('Paste'),
                  ),
                  if (_controller.text.isNotEmpty)
                    TextButton.icon(
                      onPressed: _loading ? null : _controller.clear,
                      icon: const Icon(Icons.close),
                      label: const Text('Clear'),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: _canAnalyze ? _analyze : null,
                icon: _loading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.search),
                label: Text(_loading ? 'Analyzing message...' : 'Analyze Now'),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(child: Divider()),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Text(
                      'or',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                  ),
                  Expanded(child: Divider()),
                ],
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: _loading ? null : _uploadScreenshot,
                icon: const Icon(Icons.image_outlined),
                label: const Text('Upload Screenshot'),
              ),
              const SizedBox(height: 24),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.primary.withAlpha(20),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.lightbulb_outline, color: AppColors.primary),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Tip: In WhatsApp, long-press a message, tap Share '
                        'and choose ScamShield AI (Android).',
                        style: TextStyle(fontSize: 16),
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
