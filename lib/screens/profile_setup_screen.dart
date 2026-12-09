import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import '../models/app_state.dart';
import '../theme/app_theme.dart';
import 'main_shell.dart';

class ProfileSetupScreen extends StatefulWidget {
  final String phone;
  final String name;
  const ProfileSetupScreen({super.key, required this.phone, required this.name});
  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _nameCtrl = TextEditingController();
  final _plateCtrl = TextEditingController();
  final _picker = ImagePicker();

  /// Path of the picked RC book photo (temporary until we press Continue).
  String? _rcImagePath;
  bool _loading = false;
  bool _plateTouched = false;

  // Indian registration formats:
  //  • Standard: TN09AB1234, TN09A1234, DL1CAB1234  (state + district + series + 4 digits)
  //  • Bharat series: 22BH1234AA
  static final _standardPlate = RegExp(r'^[A-Z]{2}\d{1,2}[A-Z]{0,3}\d{4}$');
  static final _bharatPlate = RegExp(r'^\d{2}BH\d{4}[A-Z]{1,2}$');

  bool get _nameValid => _nameCtrl.text.trim().length > 1;
  bool get _plateValid {
    final v = _plateCtrl.text;
    return _standardPlate.hasMatch(v) || _bharatPlate.hasMatch(v);
  }

  bool get _rcValid => _rcImagePath != null;
  bool get _valid => _nameValid && _plateValid && _rcValid;

  // The camera is only offered on phones/tablets; desktop builds get gallery only.
  bool get _cameraAvailable =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @override
  void initState() {
    super.initState();
    _nameCtrl.text = widget.name;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _plateCtrl.dispose();
    super.dispose();
  }

  // ── RC image picking ──
  Future<void> _pickRc(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        maxWidth: 1600,
        imageQuality: 85,
      );
      if (file == null || !mounted) return; // user cancelled
      setState(() => _rcImagePath = file.path);
    } catch (e) {
      debugPrint('RC image pick failed: $e');
      if (!mounted) return;
      _snack(source == ImageSource.camera
          ? 'Could not open the camera. Please check camera permission in Settings.'
          : 'Could not open your gallery. Please check photo permission in Settings.');
    }
  }

  void _showPickerSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(color: AppTheme.border, borderRadius: BorderRadius.circular(2)),
                ),
              ),
              const SizedBox(height: 16),
              Text('Upload RC book', style: AppType.sans(fontSize: 18, fontWeight: FontWeight.w700, color: AppTheme.text1)),
              const SizedBox(height: 4),
              Text('Make sure the plate number and owner name are clearly visible.',
                  style: AppType.sans(fontSize: 13, color: AppTheme.text2, fontWeight: FontWeight.w500)),
              const SizedBox(height: 12),
              if (_cameraAvailable)
                _sheetOption(
                  icon: Icons.photo_camera_outlined,
                  label: 'Take a photo',
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    _pickRc(ImageSource.camera);
                  },
                ),
              _sheetOption(
                icon: Icons.photo_library_outlined,
                label: 'Choose from gallery',
                onTap: () {
                  Navigator.pop(sheetCtx);
                  _pickRc(ImageSource.gallery);
                },
              ),
              if (_rcImagePath != null)
                _sheetOption(
                  icon: Icons.delete_outline_rounded,
                  label: 'Remove photo',
                  color: AppTheme.red,
                  onTap: () {
                    Navigator.pop(sheetCtx);
                    setState(() => _rcImagePath = null);
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sheetOption({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    Color color = AppTheme.text1,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(color: color.withOpacity(0.10), borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, size: 22, color: color == AppTheme.text1 ? AppTheme.accentDark : color),
          ),
          const SizedBox(width: 14),
          Text(label, style: AppType.sans(fontSize: 15, fontWeight: FontWeight.w600, color: color)),
        ]),
      ),
    );
  }

  void _snack(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  /// Copies the picked photo out of the temporary cache into the app's own
  /// documents folder so it survives the OS clearing the cache.
  Future<String> _persistRcImage(String tempPath) async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final rcDir = Directory('${dir.path}/rc_book');
      if (!await rcDir.exists()) await rcDir.create(recursive: true);
      final ext = tempPath.contains('.') ? tempPath.split('.').last : 'jpg';
      final saved = await File(tempPath)
          .copy('${rcDir.path}/rc_${DateTime.now().millisecondsSinceEpoch}.$ext');
      return saved.path;
    } catch (e) {
      debugPrint('Could not persist RC image: $e');
      return tempPath; // fall back to the original location
    }
  }

  Future<void> _handleContinue() async {
    setState(() => _loading = true);
    final rcPath = await _persistRcImage(_rcImagePath!);
    if (!mounted) return;
    context.read<AppState>().registerUser(
      name: _nameCtrl.text.trim(),
      phone: widget.phone,
      vehicleNumber: _plateCtrl.text,
      rcImagePath: rcPath,
    );
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const MainShell()),
      (_) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final showPlateError = _plateTouched && _plateCtrl.text.isNotEmpty && !_plateValid;

    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
          physics: const BouncingScrollPhysics(),
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Set up your profile', style: AppType.sans(fontSize: 28, fontWeight: FontWeight.w700, color: AppTheme.text1, letterSpacing: -0.2)),
              const SizedBox(height: 8),
              Text(
                'Tell us about you and your vehicle so we can personalise and verify your parking experience.',
                style: AppType.sans(fontSize: 14, color: AppTheme.text2, height: 1.5, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 28),

              // ── Full name ──
              _label('Full name'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _nameCtrl,
                textCapitalization: TextCapitalization.words,
                style: AppType.sans(fontSize: 15, fontWeight: FontWeight.w600, color: AppTheme.text1),
                decoration: const InputDecoration(hintText: 'e.g. Arjun Kumar'),
                onChanged: (_) => setState(() {}),
              ),
              const SizedBox(height: 22),

              // ── Vehicle number plate ──
              _label('Vehicle number plate'),
              const SizedBox(height: 8),
              TextFormField(
                controller: _plateCtrl,
                textCapitalization: TextCapitalization.characters,
                autocorrect: false,
                enableSuggestions: false,
                maxLength: 11,
                inputFormatters: [
                  // Letters and digits only, always upper-case (spaces / dashes are dropped).
                  FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
                  TextInputFormatter.withFunction((oldV, newV) =>
                      newV.copyWith(text: newV.text.toUpperCase())),
                ],
                style: AppType.figures(fontSize: 16, fontWeight: FontWeight.w700, color: AppTheme.text1, letterSpacing: 1.2),
                decoration: InputDecoration(
                  hintText: 'e.g. TN09AB1234',
                  counterText: '',
                  prefixIcon: const Icon(Icons.directions_car_outlined, color: AppTheme.text3),
                  errorText: showPlateError ? 'Enter a valid number plate, e.g. TN09AB1234' : null,
                  suffixIcon: _plateValid
                      ? const Icon(Icons.check_circle_rounded, color: AppTheme.green)
                      : null,
                ),
                onChanged: (_) => setState(() => _plateTouched = true),
              ),
              const SizedBox(height: 22),

              // ── RC book photo ──
              _label('RC book photo'),
              const SizedBox(height: 4),
              Text('Used to verify that the vehicle belongs to you.',
                  style: AppType.sans(fontSize: 12, color: AppTheme.text2, fontWeight: FontWeight.w500)),
              const SizedBox(height: 10),
              _rcCard(),
              const SizedBox(height: 36),

              SizedBox(
                width: double.infinity, height: 54,
                child: ElevatedButton(
                  onPressed: _valid && !_loading ? _handleContinue : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.accent,
                    foregroundColor: AppTheme.text1,
                    disabledBackgroundColor: AppTheme.border,
                    disabledForegroundColor: AppTheme.text3,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  child: _loading
                      ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(color: AppTheme.text1, strokeWidth: 2.5))
                      : Text('Continue', style: AppType.sans(fontSize: 16, fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _rcCard() {
    // Empty state: tappable upload box.
    if (_rcImagePath == null) {
      return InkWell(
        onTap: _showPickerSheet,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
          decoration: BoxDecoration(
            color: AppTheme.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.border, width: 1.5),
          ),
          child: Column(children: [
            Container(
              width: 52, height: 52,
              decoration: const BoxDecoration(color: AppTheme.parkingBg, shape: BoxShape.circle),
              child: const Icon(Icons.add_a_photo_outlined, color: AppTheme.accentDark, size: 24),
            ),
            const SizedBox(height: 12),
            Text('Add RC book photo', style: AppType.sans(fontSize: 15, fontWeight: FontWeight.w700, color: AppTheme.text1)),
            const SizedBox(height: 4),
            Text(_cameraAvailable ? 'Take a photo or choose from gallery' : 'Choose an image from your files',
                style: AppType.sans(fontSize: 12, color: AppTheme.text2, fontWeight: FontWeight.w500)),
          ]),
        ),
      );
    }

    // Filled state: preview + change button.
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(children: [
        GestureDetector(
          onTap: () => _openFullPreview(),
          child: Image.file(
            File(_rcImagePath!),
            width: double.infinity,
            height: 200,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => Container(
              height: 200,
              color: AppTheme.bg,
              alignment: Alignment.center,
              child: Text('Could not load image', style: AppType.sans(color: AppTheme.text2)),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(children: [
            const Icon(Icons.check_circle_rounded, color: AppTheme.green, size: 18),
            const SizedBox(width: 8),
            Expanded(child: Text('RC book added', style: AppType.sans(fontSize: 13, fontWeight: FontWeight.w600, color: AppTheme.text1))),
            TextButton(
              onPressed: _showPickerSheet,
              child: Text('Change', style: AppType.sans(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.accentDark)),
            ),
          ]),
        ),
      ]),
    );
  }

  void _openFullPreview() {
    showDialog(
      context: context,
      builder: (_) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(12),
        child: InteractiveViewer(child: Image.file(File(_rcImagePath!))),
      ),
    );
  }

  Widget _label(String t) => Text(t, style: AppType.sans(fontSize: 13, fontWeight: FontWeight.w700, color: AppTheme.text1));
}
