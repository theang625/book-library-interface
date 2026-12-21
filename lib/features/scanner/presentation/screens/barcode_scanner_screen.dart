import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/circulation_repository.dart';
import '../../domain/models/circulation_models.dart';
import '../widgets/borrow_return_sheets.dart';

class BarcodeScannerScreen extends StatefulWidget {
  final CirculationMode initialMode;
  final CirculationRepository? repository;
  final VoidCallback? onToggleTheme;
  final bool isDarkMode;

  const BarcodeScannerScreen({
    super.key,
    this.initialMode = CirculationMode.borrow,
    this.repository,
    this.onToggleTheme,
    this.isDarkMode = false,
  });

  @override
  State<BarcodeScannerScreen> createState() => _BarcodeScannerScreenState();
}

class _BarcodeScannerScreenState extends State<BarcodeScannerScreen> {
  late final CirculationRepository _repository;
  late final MobileScannerController _cameraController;
  final TextEditingController _manualController = TextEditingController();

  late CirculationMode _mode;
  bool _torchOn = false;
  bool _isLookingUp = false;
  String? _lookingUpCode;
  String? _notFoundError;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? CirculationRepository();
    _mode = widget.initialMode;
    _cameraController = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
    );
  }

  @override
  void dispose() {
    _cameraController.dispose();
    _manualController.dispose();
    super.dispose();
  }

  Future<void> _onBarcodeDetected(BarcodeCapture capture) async {
    if (_isLookingUp) return;
    final rawValue = capture.barcodes.firstOrNull?.rawValue?.trim();
    if (rawValue == null || rawValue.isEmpty) return;
    await _lookupBarcode(rawValue);
  }

  Future<void> _lookupBarcode(String rawCode) async {
    final code = rawCode.trim().toUpperCase();
    if (code.isEmpty) {
      setState(() {
        _notFoundError = 'Please enter a barcode (e.g. LIB-00001425).';
      });
      return;
    }

    setState(() {
      _isLookingUp = true;
      _lookingUpCode = code;
      _notFoundError = null;
    });

    final result = await _repository.lookupByBarcode(code);
    if (!mounted) return;

    setState(() {
      _isLookingUp = false;
      _lookingUpCode = null;
    });

    if (result == null) {
      setState(() {
        _notFoundError = 'Barcode "$code" not found in the library system.';
      });
      return;
    }

    _manualController.clear();

    final receipt = _mode == CirculationMode.borrow
        ? await showBorrowCheckoutSheet(
            context,
            scanned: result,
            repository: _repository,
          )
        : await showReturnCheckinSheet(
            context,
            scanned: result,
            repository: _repository,
          );

    if (receipt == null || !mounted) return;

    final scanAnother = await showCirculationReceiptSheet(
      context,
      receipt: receipt,
    );
    if (scanAnother == false && mounted && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Circulation Scanner',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            Text(
              _mode == CirculationMode.borrow
                  ? 'Scan copy barcode to issue a loan'
                  : 'Scan returned copy to check in',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w400,
                color: isDark
                    ? const Color(0xFF94A3B8)
                    : AppColors.textSecondary,
              ),
            ),
          ],
        ),
        actions: [
          if (widget.onToggleTheme != null)
            IconButton(
              tooltip: widget.isDarkMode ? 'Light mode' : 'Dark mode',
              onPressed: widget.onToggleTheme,
              icon: Icon(
                widget.isDarkMode
                    ? Icons.light_mode_rounded
                    : Icons.dark_mode_outlined,
              ),
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 116),
        children: [
          // Borrow vs Return Mode Switcher
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF151929) : AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                _ModeButton(
                  icon: Icons.outbox_rounded,
                  label: 'Borrow Book',
                  selected: _mode == CirculationMode.borrow,
                  onTap: () => setState(() {
                    _mode = CirculationMode.borrow;
                    _notFoundError = null;
                  }),
                ),
                _ModeButton(
                  icon: Icons.move_to_inbox_rounded,
                  label: 'Return Book',
                  selected: _mode == CirculationMode.returnBook,
                  onTap: () => setState(() {
                    _mode = CirculationMode.returnBook;
                    _notFoundError = null;
                  }),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Live Camera Scanner Viewport (300dp height)
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: SizedBox(
              height: 290,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  MobileScanner(
                    controller: _cameraController,
                    onDetect: _onBarcodeDetected,
                    errorBuilder: (context, error) => Container(
                      color: const Color(0xFF0F172A),
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.videocam_off_rounded,
                            color: Color(0xFF94A3B8),
                            size: 40,
                          ),
                          const SizedBox(height: 10),
                          const Text(
                            'Camera unavailable on this device',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Use the manual LIB-barcode input below to test Borrow & Return.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.72),
                              fontSize: 12.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Subtle dark frame + centered scan box
                  IgnorePointer(
                    child: Container(
                      color: Colors.black.withValues(alpha: 0.28),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 240,
                              height: 130,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: _mode == CirculationMode.borrow
                                      ? const Color(0xFF93C5FD)
                                      : const Color(0xFF5EEAD4),
                                  width: 2.5,
                                ),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.6),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Text(
                                'Align LIB-XXXXXXXX barcode inside frame',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Top-right Flashlight & Switch Camera controls
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Row(
                      children: [
                        _CameraControlButton(
                          icon: _torchOn
                              ? Icons.flash_on_rounded
                              : Icons.flash_off_rounded,
                          tooltip: 'Toggle Flashlight',
                          active: _torchOn,
                          onTap: () async {
                            await _cameraController.toggleTorch();
                            if (!mounted) return;
                            setState(() => _torchOn = !_torchOn);
                          },
                        ),
                        const SizedBox(width: 8),
                        _CameraControlButton(
                          icon: Icons.cameraswitch_rounded,
                          tooltip: 'Switch Camera',
                          onTap: () => _cameraController.switchCamera(),
                        ),
                      ],
                    ),
                  ),

                  // Loading overlay while looking up barcode
                  if (_isLookingUp)
                    Container(
                      color: Colors.black.withValues(alpha: 0.72),
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const CircularProgressIndicator(
                              color: Colors.white,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Looking up ${_lookingUpCode ?? 'barcode'}...',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Manual Barcode Fallback Input (essential for Android emulator)
          const Text(
            'Manual Barcode Entry',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _manualController,
                  textCapitalization: TextCapitalization.characters,
                  onSubmitted: _lookupBarcode,
                  decoration: InputDecoration(
                    hintText: 'LIB-00001425',
                    prefixIcon: const Icon(Icons.qr_code_2_rounded, size: 20),
                    filled: true,
                    fillColor: isDark
                        ? const Color(0xFF1A1E2E)
                        : AppColors.surface,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: isDark
                            ? const Color(0xFF2B3147)
                            : AppColors.borderFaint,
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: isDark
                            ? const Color(0xFF2B3147)
                            : AppColors.borderFaint,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              SizedBox(
                height: 48,
                child: FilledButton(
                  onPressed: _isLookingUp
                      ? null
                      : () => _lookupBarcode(_manualController.text),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.onPrimary,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text(
                    'Lookup',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),

          // 404 Not Found Banner
          if (_notFoundError != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF451218) : AppColors.errorSoft,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark
                      ? const Color(0xFF991B1B)
                      : AppColors.errorBorderSoft,
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    color: isDark ? const Color(0xFFFCA5A5) : AppColors.error,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _notFoundError!,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: isDark
                            ? const Color(0xFFFECACA)
                            : AppColors.onErrorSoft,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 18),

          // Quick test barcodes for emulator testing
          Text(
            'Quick Test Barcodes (for Emulator)',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: isDark ? const Color(0xFF94A3B8) : AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _QuickBarcodeChip(
                code: 'LIB-00001425',
                hint: 'Available',
                onTap: () => _lookupBarcode('LIB-00001425'),
              ),
              _QuickBarcodeChip(
                code: 'LIB-00003101',
                hint: 'Available',
                onTap: () => _lookupBarcode('LIB-00003101'),
              ),
              _QuickBarcodeChip(
                code: 'LIB-00001428',
                hint: 'Borrowed',
                onTap: () => _lookupBarcode('LIB-00001428'),
              ),
              _QuickBarcodeChip(
                code: 'LIB-00002091',
                hint: 'Overdue',
                onTap: () => _lookupBarcode('LIB-00002091'),
              ),
              _QuickBarcodeChip(
                code: 'LIB-00002092',
                hint: 'Damaged',
                onTap: () => _lookupBarcode('LIB-00002092'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ModeButton({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? (isDark ? const Color(0xFF252C44) : AppColors.surface)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(11),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 17,
                color: selected
                    ? (isDark ? Colors.white : AppColors.primary)
                    : (isDark
                          ? const Color(0xFF94A3B8)
                          : AppColors.textSecondary),
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected
                      ? (isDark ? Colors.white : AppColors.primary)
                      : (isDark
                            ? const Color(0xFF94A3B8)
                            : AppColors.textSecondary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CameraControlButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool active;
  final VoidCallback onTap;

  const _CameraControlButton({
    required this.icon,
    required this.tooltip,
    this.active = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: active
          ? AppColors.primary
          : Colors.black.withValues(alpha: 0.55),
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        icon: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }
}

class _QuickBarcodeChip extends StatelessWidget {
  final String code;
  final String hint;
  final VoidCallback onTap;

  const _QuickBarcodeChip({
    required this.code,
    required this.hint,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return ActionChip(
      onPressed: onTap,
      backgroundColor: isDark ? const Color(0xFF1A1E2E) : AppColors.surface,
      side: BorderSide(
        color: isDark ? const Color(0xFF2B3147) : AppColors.borderFaint,
      ),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      label: Text(
        '$code · $hint',
        style: const TextStyle(
          fontFamily: 'monospace',
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
