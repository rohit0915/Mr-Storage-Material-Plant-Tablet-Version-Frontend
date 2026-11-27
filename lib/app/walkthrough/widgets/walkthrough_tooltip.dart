import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../models/walkthrough_step.dart';
import '../services/walkthrough_voice_service.dart';

/// Floating tooltip card with:
/// - Rounded corners (16px)
/// - Subtle multi-layered elevation shadow
/// - Crisp white background
/// - Directional arrow pointer pointing towards the spotlight
/// - Status badge: "• 🔊 Voice: Speaking..." or "✓ Voice: Finished"
/// - Feature title and detailed description
/// - Interactive Deep-Dive Box (if configured for this step)
/// - Step indicator (e.g. 4 of 26)
/// - Back and Next/Finish action buttons
/// - Close (X) icon at top-right
class WalkthroughTooltip extends StatelessWidget {
  const WalkthroughTooltip({
    super.key,
    required this.step,
    required this.currentStepIndex,
    required this.totalSteps,
    required this.onNext,
    required this.onBack,
    required this.onClose,
    required this.voiceState,
    required this.onVoiceToggle,
    this.arrowDirection = ArrowDirection.up,
    this.arrowHorizontalOffset = 0.5,
  });

  final WalkthroughStep step;
  final int currentStepIndex;
  final int totalSteps;
  final VoidCallback onNext;
  final VoidCallback onBack;
  final VoidCallback onClose;
  final VoiceNarrationState voiceState;
  final VoidCallback onVoiceToggle;
  final ArrowDirection arrowDirection;
  final double arrowHorizontalOffset;

  bool get isFirstStep => currentStepIndex == 0;
  bool get isLastStep => currentStepIndex >= totalSteps - 1;

  static const _fallbackStyle = TextStyle(
    fontFamilyFallback: ['Roboto', 'SF Pro Text', 'Segoe UI', 'Arial', 'sans-serif'],
  );

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final padding = MediaQuery.paddingOf(context);
    final viewInsets = MediaQuery.viewInsetsOf(context);
    final safeHeight = size.height - padding.top - padding.bottom - viewInsets.bottom;
    final maxCardHeight = (safeHeight * 0.70).clamp(320.0, 560.0);

    final isArrowUp = arrowDirection == ArrowDirection.up;
    final isArrowDown = arrowDirection == ArrowDirection.down;
    final showArrow = step.showArrow && (isArrowUp || isArrowDown);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Top Pointer Arrow (pointing UP towards spotlight)
        if (showArrow && isArrowUp)
          CustomPaint(
            size: const Size(double.infinity, 10),
            painter: _PointerArrowPainter(
              direction: ArrowDirection.up,
              offsetRatio: arrowHorizontalOffset,
              color: Colors.white,
              borderColor: const Color(0xFFE2E8F0),
            ),
          ),

        // Main Tooltip White Card
        Container(
          constraints: BoxConstraints(
            maxHeight: maxCardHeight,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE2E8F0), width: 1),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.08),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.16),
                blurRadius: 28,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top Bar: Voice Badge & Close (X) Icon (Pinned)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 12, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    _VoiceStatusBadge(
                      state: voiceState,
                      customBadgeText: step.badgeText,
                      onTap: onVoiceToggle,
                    ),
                    _CloseButton(onTap: onClose),
                  ],
                ),
              ),
              const Divider(color: Color(0xFFF1F5F9), height: 1),

              // Scrollable Body
              Flexible(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Feature Title
                      Text(
                        step.title,
                        style: GoogleFonts.inter(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF0F172A),
                          letterSpacing: -0.2,
                          textStyle: _fallbackStyle,
                        ),
                      ),
                      const SizedBox(height: 6),

                      // Feature Description
                      Text(
                        step.description,
                        style: GoogleFonts.inter(
                          fontSize: 13.5,
                          height: 1.45,
                          fontWeight: FontWeight.w400,
                          color: const Color(0xFF475569),
                          textStyle: _fallbackStyle,
                        ),
                      ),

                      // Interactive Deep-Dive Box
                      if (step.hasDeepDive) ...[
                        const SizedBox(height: 14),
                        Container(
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: const Color(0xFFE2E8F0),
                              width: 1,
                            ),
                          ),
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                step.deepDivePrompt!,
                                style: GoogleFonts.inter(
                                  fontSize: 12.5,
                                  height: 1.4,
                                  fontWeight: FontWeight.w500,
                                  color: const Color(0xFF334155),
                                  textStyle: _fallbackStyle,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Material(
                                color: const Color(0xFF00966D),
                                borderRadius: BorderRadius.circular(8),
                                child: InkWell(
                                  onTap: step.onDeepDive ?? onNext,
                                  borderRadius: BorderRadius.circular(8),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 9,
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        Icon(
                                          step.deepDiveIcon ?? Icons.search_rounded,
                                          size: 16,
                                          color: Colors.white,
                                        ),
                                        const SizedBox(width: 8),
                                        Flexible(
                                          child: Text(
                                            step.deepDiveButtonLabel!,
                                            style: GoogleFonts.inter(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color: Colors.white,
                                              textStyle: _fallbackStyle,
                                            ),
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              const Divider(color: Color(0xFFE2E8F0), height: 1),

              // Bottom Navigation & Step Counter Bar (Pinned)
              Container(
                color: const Color(0xFFF8FAFC),
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Step counter
                    Text(
                      '${currentStepIndex + 1} of $totalSteps',
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF64748B),
                        textStyle: _fallbackStyle,
                      ),
                    ),

                    // Back & Next Buttons
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _NavButton(
                          label: '← Back',
                          isPrimary: false,
                          isDisabled: isFirstStep,
                          onTap: isFirstStep ? null : onBack,
                        ),
                        const SizedBox(width: 8),
                        _NavButton(
                          label: isLastStep ? 'Finish' : 'Next →',
                          isPrimary: true,
                          isDisabled: false,
                          onTap: onNext,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Bottom Pointer Arrow (pointing DOWN towards spotlight)
        if (showArrow && isArrowDown)
          CustomPaint(
            size: const Size(double.infinity, 10),
            painter: _PointerArrowPainter(
              direction: ArrowDirection.down,
              offsetRatio: arrowHorizontalOffset,
              color: Colors.white,
              borderColor: const Color(0xFFE2E8F0),
            ),
          ),
      ],
    );
  }
}

/// Voice status badge widget with speaking pulse and finished indicators.
class _VoiceStatusBadge extends StatelessWidget {
  const _VoiceStatusBadge({
    required this.state,
    required this.onTap,
    this.customBadgeText,
  });

  final VoiceNarrationState state;
  final VoidCallback onTap;
  final String? customBadgeText;

  static const _fallbackStyle = TextStyle(
    fontFamilyFallback: ['Roboto', 'SF Pro Text', 'Segoe UI', 'Arial', 'sans-serif'],
  );

  @override
  Widget build(BuildContext context) {
    Color bgColor;
    Color textColor;
    Color borderColor;
    String label;
    IconData? icon;

    switch (state) {
      case VoiceNarrationState.speaking:
        bgColor = const Color(0xFFEFF6FF);
        borderColor = const Color(0xFFBFDBFE);
        textColor = const Color(0xFF1D4ED8);
        icon = Icons.volume_up_rounded;
        label = customBadgeText ?? 'Voice: Speaking...';
        break;
      case VoiceNarrationState.finished:
        bgColor = const Color(0xFFECFDF5);
        borderColor = const Color(0xFFA7F3D0);
        textColor = const Color(0xFF047857);
        icon = Icons.check_circle_rounded;
        label = customBadgeText ?? 'Voice: Finished';
        break;
      case VoiceNarrationState.disabled:
        bgColor = const Color(0xFFF1F5F9);
        borderColor = const Color(0xFFE2E8F0);
        textColor = const Color(0xFF64748B);
        icon = Icons.volume_off_rounded;
        label = customBadgeText ?? 'Voice: Muted';
        break;
      case VoiceNarrationState.idle:
        bgColor = const Color(0xFFF8FAFC);
        borderColor = const Color(0xFFE2E8F0);
        textColor = const Color(0xFF475569);
        icon = Icons.volume_up_outlined;
        label = customBadgeText ?? 'Voice Guidance';
        break;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: borderColor, width: 1),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4.5),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 13, color: textColor),
              const SizedBox(width: 5),
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: textColor,
                  textStyle: _fallbackStyle,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Close (X) icon button in top-right of tooltip card.
class _CloseButton extends StatelessWidget {
  const _CloseButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: const Padding(
          padding: EdgeInsets.all(4),
          child: Icon(
            Icons.close_rounded,
            size: 18,
            color: Color(0xFF94A3B8),
          ),
        ),
      ),
    );
  }
}

/// Navigation button (Back / Next / Finish) in bottom bar of tooltip.
class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.label,
    required this.isPrimary,
    required this.isDisabled,
    required this.onTap,
  });

  final String label;
  final bool isPrimary;
  final bool isDisabled;
  final VoidCallback? onTap;

  static const _fallbackStyle = TextStyle(
    fontFamilyFallback: ['Roboto', 'SF Pro Text', 'Segoe UI', 'Arial', 'sans-serif'],
  );

  @override
  Widget build(BuildContext context) {
    if (isPrimary) {
      // Next / Finish (Blue filled button)
      return Material(
        color: const Color(0xFF2563EB),
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: isDisabled ? null : onTap,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            child: Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: Colors.white,
                textStyle: _fallbackStyle,
              ),
            ),
          ),
        ),
      );
    }

    // Back (Subtle outlined/light button)
    return Material(
      color: isDisabled ? const Color(0xFFF8FAFC) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(8),
        side: BorderSide(
          color: isDisabled ? const Color(0xFFE2E8F0) : const Color(0xFFCBD5E1),
          width: 1,
        ),
      ),
      child: InkWell(
        onTap: isDisabled ? null : onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
              color: isDisabled ? const Color(0xFF94A3B8) : const Color(0xFF334155),
              textStyle: _fallbackStyle,
            ),
          ),
        ),
      ),
    );
  }
}

/// Pointer arrow direction.
enum ArrowDirection { up, down, none }

/// Custom painter rendering a crisp triangular pointer pointing at the spotlight.
class _PointerArrowPainter extends CustomPainter {
  const _PointerArrowPainter({
    required this.direction,
    required this.offsetRatio,
    required this.color,
    required this.borderColor,
  });

  final ArrowDirection direction;
  final double offsetRatio;
  final Color color;
  final Color borderColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (direction == ArrowDirection.none) return;

    final arrowWidth = 16.0;
    final arrowHeight = size.height;
    final centerX = (size.width * offsetRatio).clamp(arrowWidth, size.width - arrowWidth);

    final path = Path();
    final borderPath = Path();

    if (direction == ArrowDirection.up) {
      // Tip points UP
      path.moveTo(centerX - (arrowWidth / 2), arrowHeight);
      path.lineTo(centerX, 0);
      path.lineTo(centerX + (arrowWidth / 2), arrowHeight);
      path.close();

      borderPath.moveTo(centerX - (arrowWidth / 2), arrowHeight);
      borderPath.lineTo(centerX, 0);
      borderPath.lineTo(centerX + (arrowWidth / 2), arrowHeight);
    } else {
      // Tip points DOWN
      path.moveTo(centerX - (arrowWidth / 2), 0);
      path.lineTo(centerX, arrowHeight);
      path.lineTo(centerX + (arrowWidth / 2), 0);
      path.close();

      borderPath.moveTo(centerX - (arrowWidth / 2), 0);
      borderPath.lineTo(centerX, arrowHeight);
      borderPath.lineTo(centerX + (arrowWidth / 2), 0);
    }

    final fillPaint = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    canvas.drawPath(path, fillPaint);

    final borderPaint = Paint()
      ..color = borderColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawPath(borderPath, borderPaint);
  }

  @override
  bool shouldRepaint(covariant _PointerArrowPainter oldDelegate) {
    return oldDelegate.offsetRatio != offsetRatio ||
        oldDelegate.direction != direction ||
        oldDelegate.color != color ||
        oldDelegate.borderColor != borderColor;
  }
}
