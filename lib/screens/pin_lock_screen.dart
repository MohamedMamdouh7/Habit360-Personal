import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import '../l10n/app_strings.dart';
import '../theme/app_theme.dart';

enum PinLockMode { unlock, create }

/// Clean 4-digit PIN passcode lock screen with optional biometric unlock.
class PinLockScreen extends StatefulWidget {
  const PinLockScreen({
    super.key,
    required this.mode,
    this.expectedPin,
    this.biometricsEnabled = false,
    this.onUnlocked,
    this.onPinCreated,
  });

  final PinLockMode mode;
  final String? expectedPin;
  final bool biometricsEnabled;
  final VoidCallback? onUnlocked;
  final ValueChanged<String>? onPinCreated;

  @override
  State<PinLockScreen> createState() => _PinLockScreenState();
}

class _PinLockScreenState extends State<PinLockScreen> {
  final LocalAuthentication _auth = LocalAuthentication();
  String _entered = '';
  String? _firstPin;
  String? _error;

  @override
  void initState() {
    super.initState();
    if (widget.mode == PinLockMode.unlock &&
        widget.biometricsEnabled &&
        !kIsWeb) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _tryBiometrics());
    }
  }

  Future<void> _tryBiometrics() async {
    if (kIsWeb || !mounted) return;
    final reason = AppStrings.of(context).biometrics;
    try {
      final supported = await _auth.isDeviceSupported();
      final canCheck = await _auth.canCheckBiometrics;
      if (!supported && !canCheck) return;
      final ok = await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: true,
      );
      if (ok && mounted) {
        widget.onUnlocked?.call();
      }
    } catch (_) {}
  }

  void _onDigit(String d) {
    if (_entered.length >= 4) return;
    HapticFeedback.selectionClick();
    setState(() {
      _entered += d;
      _error = null;
    });
    if (_entered.length == 4) {
      Future.delayed(const Duration(milliseconds: 120), _handleComplete);
    }
  }

  void _onBackspace() {
    if (_entered.isEmpty) return;
    HapticFeedback.selectionClick();
    setState(() {
      _entered = _entered.substring(0, _entered.length - 1);
      _error = null;
    });
  }

  void _handleComplete() {
    if (!mounted) return;
    final s = AppStrings.of(context);
    if (widget.mode == PinLockMode.unlock) {
      if (_entered == widget.expectedPin) {
        HapticFeedback.mediumImpact();
        widget.onUnlocked?.call();
      } else {
        HapticFeedback.heavyImpact();
        setState(() {
          _entered = '';
          _error = s.wrongPin;
        });
      }
    } else {
      if (_firstPin == null) {
        setState(() {
          _firstPin = _entered;
          _entered = '';
        });
      } else if (_entered == _firstPin) {
        HapticFeedback.mediumImpact();
        widget.onPinCreated?.call(_entered);
      } else {
        HapticFeedback.heavyImpact();
        setState(() {
          _firstPin = null;
          _entered = '';
          _error = s.pinsDoNotMatch;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final s = AppStrings.of(context);

    final title = widget.mode == PinLockMode.unlock
        ? s.enterPin
        : (_firstPin == null ? s.createPin : s.confirmPin);

    return Scaffold(
      appBar: widget.mode == PinLockMode.create
          ? AppBar(
              leading: IconButton(
                icon: const Icon(Icons.chevron_left_rounded, size: 28),
                onPressed: () => Navigator.of(context).pop(),
              ),
            )
          : null,
      body: SafeArea(
        child: Column(
          children: [
            const Spacer(flex: 2),
            Container(
              width: 68,
              height: 68,
              decoration: BoxDecoration(
                color: palette.primaryAccent.withValues(alpha: 0.16),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.lock_outline_rounded,
                size: 32,
                color: palette.primaryAccent,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(4, (i) {
                final filled = i < _entered.length;
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 140),
                  margin: const EdgeInsets.symmetric(horizontal: 10),
                  width: 18,
                  height: 18,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: filled
                        ? palette.tealAccent
                        : palette.divider.withValues(alpha: 0.5),
                    border: Border.all(
                      color: filled ? palette.tealAccent : palette.textMuted,
                      width: 1.5,
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 14),
            SizedBox(
              height: 22,
              child: _error != null
                  ? Text(
                      _error!,
                      style: TextStyle(
                        color: palette.danger,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    )
                  : null,
            ),
            const Spacer(),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 42),
                child: Column(
                  children: [
                    _buildRow(['1', '2', '3']),
                    const SizedBox(height: 14),
                    _buildRow(['4', '5', '6']),
                    const SizedBox(height: 14),
                    _buildRow(['7', '8', '9']),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        SizedBox(
                          width: 72,
                          height: 72,
                          child: (widget.mode == PinLockMode.unlock &&
                                  widget.biometricsEnabled)
                              ? IconButton(
                                  onPressed: _tryBiometrics,
                                  icon: Icon(
                                    Icons.fingerprint_rounded,
                                    color: palette.tealAccent,
                                    size: 32,
                                  ),
                                )
                              : null,
                        ),
                        _KeyBtn(
                          label: '0',
                          onTap: () => _onDigit('0'),
                        ),
                        SizedBox(
                          width: 72,
                          height: 72,
                          child: IconButton(
                            onPressed: _onBackspace,
                            icon: Icon(
                              Icons.backspace_outlined,
                              color: palette.textSecondary,
                              size: 26,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const Spacer(flex: 2),
          ],
        ),
      ),
    );
  }

  Widget _buildRow(List<String> digits) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: digits
          .map((d) => _KeyBtn(label: d, onTap: () => _onDigit(d)))
          .toList(),
    );
  }
}

class _KeyBtn extends StatelessWidget {
  const _KeyBtn({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      color: palette.cardBg,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 72,
          height: 72,
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                color: palette.textPrimary,
                fontSize: 26,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
