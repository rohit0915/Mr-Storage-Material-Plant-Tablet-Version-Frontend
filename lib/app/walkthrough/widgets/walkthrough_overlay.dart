import 'dart:math';
import 'package:flutter/material.dart';
import '../controllers/walkthrough_controller.dart';
import '../models/walkthrough_step.dart';
import 'spotlight_painter.dart';
import 'walkthrough_tooltip.dart';

/// Full-screen overlay widget containing:
/// 1. Dark transparent backdrop with animated spotlight cutout and glowing white border.
/// 2. Floating responsive tooltip card dynamically positioned above/below the target.
/// 3. Pointer arrow pointing directly at the target center.
/// 4. Background touch blocking (with optional target pass-through).
class WalkthroughOverlay extends StatelessWidget {
  const WalkthroughOverlay({
    super.key,
    required this.controller,
    required this.onDismiss,
  });

  final WalkthroughController controller;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([controller, controller.animationController]),
      builder: (context, _) {
        if (!controller.isTourActive || controller.currentStep == null) {
          return const SizedBox.shrink();
        }

        final screenSize = MediaQuery.of(context).size;
        final step = controller.currentStep!;

        // Interpolate animated spotlight rect and border radius
        final animatedRect = _interpolateRect(
          controller.previousTargetRect,
          controller.currentTargetRect,
          controller.curvedAnimation.value,
        );

        final animatedRadius = _interpolateRadius(
          controller.previousTargetRadius,
          controller.currentTargetRadius,
          controller.curvedAnimation.value,
        );

        return Stack(
          children: [
            // 1. Fullscreen CustomPaint with Spotlight Cutout & Glowing White Border
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  // Do not dismiss by tapping outside backdrop
                },
                child: CustomPaint(
                  painter: SpotlightPainter(
                    targetRect: animatedRect,
                    borderRadius: animatedRadius,
                    overlayColor: const Color(0xB8090D1A), // Dark semi-transparent
                    borderColor: const Color(0xFFFFFFFF),
                    borderWidth: 2.2,
                    glowColor: const Color(0x66FFFFFF),
                    glowWidth: 4.5,
                  ),
                ),
              ),
            ),

            // 2. Optional target pass-through click zone
            if (step.allowTargetClick && animatedRect != null)
              Positioned.fromRect(
                rect: animatedRect,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () {
                    // Tap passes through to target
                  },
                ),
              ),

            // 3. Floating Tooltip Card with Arrow
            _buildFloatingTooltip(
              context: context,
              step: step,
              targetRect: animatedRect,
              screenSize: screenSize,
            ),
          ],
        );
      },
    );
  }

  Widget _buildFloatingTooltip({
    required BuildContext context,
    required WalkthroughStep step,
    required Rect? targetRect,
    required Size screenSize,
  }) {
    final mediaQuery = MediaQuery.of(context);
    final viewInsets = mediaQuery.viewInsets;
    final padding = mediaQuery.padding;

    final availableWidth = screenSize.width;
    // On tablets, width can be up to 440px; on mobile, takes available space minus margins
    final tooltipWidth = (availableWidth - 36).clamp(300.0, 440.0);
    const arrowHeight = 10.0;
    const spacingFromTarget = 10.0;

    // Default center placement when target is not located on screen
    if (targetRect == null || targetRect.isEmpty) {
      return Center(
        child: SizedBox(
          width: tooltipWidth,
          child: Material(
            type: MaterialType.transparency,
            child: WalkthroughTooltip(
              step: step,
              currentStepIndex: controller.currentStepIndex,
              totalSteps: controller.totalSteps,
              onNext: controller.next,
              onBack: controller.previous,
              onClose: controller.skip,
              voiceState: controller.voiceService.narrationState,
              onVoiceToggle: controller.voiceService.toggleVoice,
              arrowDirection: ArrowDirection.none,
            ),
          ),
        ),
      );
    }

    final safeTop = padding.top + 12.0;
    final safeBottom = screenSize.height - padding.bottom - viewInsets.bottom - 12.0;
    final availableHeight = (safeBottom - safeTop).clamp(240.0, screenSize.height);
    final cardHeightAllowance = (availableHeight * 0.70).clamp(320.0, 560.0);

    // Determine vertical placement: top or bottom
    final spaceAbove = targetRect.top - safeTop;
    final spaceBelow = safeBottom - targetRect.bottom;

    bool placeBelow;
    switch (step.tooltipPosition) {
      case TooltipPosition.top:
        if (spaceAbove >= 200.0 || spaceAbove >= spaceBelow) {
          placeBelow = false;
        } else {
          placeBelow = true;
        }
        break;
      case TooltipPosition.bottom:
        if (spaceBelow >= 200.0 || spaceBelow >= spaceAbove) {
          placeBelow = true;
        } else {
          placeBelow = false;
        }
        break;
      case TooltipPosition.center:
        return Center(
          child: SizedBox(
            width: tooltipWidth,
            child: Material(
              type: MaterialType.transparency,
              child: WalkthroughTooltip(
                step: step,
                currentStepIndex: controller.currentStepIndex,
                totalSteps: controller.totalSteps,
                onNext: controller.next,
                onBack: controller.previous,
                onClose: controller.skip,
                voiceState: controller.voiceService.narrationState,
                onVoiceToggle: controller.voiceService.toggleVoice,
                arrowDirection: ArrowDirection.none,
              ),
            ),
          ),
        );
      case TooltipPosition.auto:
      default:
        if (spaceBelow >= cardHeightAllowance + arrowHeight + spacingFromTarget) {
          placeBelow = true;
        } else if (spaceAbove >= cardHeightAllowance + arrowHeight + spacingFromTarget) {
          placeBelow = false;
        } else {
          placeBelow = spaceBelow >= spaceAbove;
        }
        break;
    }

    // Calculate Tooltip Horizontal Position (X)
    final targetCenterX = targetRect.center.dx;
    double tooltipLeft = targetCenterX - (tooltipWidth / 2);

    // Clamp horizontally to stay comfortably inside the screen boundaries
    const screenMargin = 16.0;
    tooltipLeft = tooltipLeft.clamp(
      screenMargin,
      availableWidth - tooltipWidth - screenMargin,
    );

    // Calculate Arrow Horizontal Offset Ratio (0.0 to 1.0) along the card width
    final arrowOffsetInCard = targetCenterX - tooltipLeft;
    final arrowRatio = (arrowOffsetInCard / tooltipWidth).clamp(0.08, 0.92);

    // Calculate Tooltip Vertical Position (Y)
    double? tooltipTop;
    double? tooltipBottom;

    if (placeBelow) {
      tooltipTop = targetRect.bottom + spacingFromTarget;
      // Clamp to ensure card never overflows safeBottom
      final maxTop = safeBottom - cardHeightAllowance;
      if (tooltipTop > maxTop) {
        if (spaceAbove > spaceBelow + 40.0) {
          placeBelow = false;
          tooltipTop = null;
          tooltipBottom = (screenSize.height - targetRect.top) + spacingFromTarget;
        } else {
          tooltipTop = max(safeTop, maxTop);
        }
      }
    } else {
      tooltipBottom = (screenSize.height - targetRect.top) + spacingFromTarget;
      final maxBottom = screenSize.height - safeTop - cardHeightAllowance;
      if (tooltipBottom > maxBottom) {
        if (spaceBelow > spaceAbove + 40.0) {
          placeBelow = true;
          tooltipBottom = null;
          tooltipTop = max(safeTop, safeBottom - cardHeightAllowance);
        } else {
          tooltipBottom = max(padding.bottom + 12.0, maxBottom);
        }
      }
    }

    return Positioned(
      left: tooltipLeft,
      top: tooltipTop,
      bottom: tooltipBottom,
      width: tooltipWidth,
      child: FadeTransition(
        opacity: controller.curvedAnimation,
        child: Material(
          type: MaterialType.transparency,
          child: WalkthroughTooltip(
            step: step,
            currentStepIndex: controller.currentStepIndex,
            totalSteps: controller.totalSteps,
            onNext: controller.next,
            onBack: controller.previous,
            onClose: controller.skip,
            voiceState: controller.voiceService.narrationState,
            onVoiceToggle: controller.voiceService.toggleVoice,
            arrowDirection: placeBelow ? ArrowDirection.up : ArrowDirection.down,
            arrowHorizontalOffset: arrowRatio,
          ),
        ),
      ),
    );
  }

  Rect? _interpolateRect(Rect? begin, Rect? end, double t) {
    if (begin == null) return end;
    if (end == null) return begin;
    return Rect.lerp(begin, end, t);
  }

  BorderRadius _interpolateRadius(BorderRadius begin, BorderRadius end, double t) {
    return BorderRadius.lerp(begin, end, t) ?? end;
  }
}
