import 'dart:async';
import 'package:flutter/material.dart';

/// Positioning options for the floating tooltip card relative to the spotlight target.
enum TooltipPosition {
  /// Automatically calculates whether above or below has more space.
  auto,

  /// Tooltip card is positioned directly above the spotlight target.
  top,

  /// Tooltip card is positioned directly below the spotlight target.
  bottom,

  /// Tooltip card is positioned to the left of the spotlight target.
  left,

  /// Tooltip card is positioned to the right of the spotlight target.
  right,

  /// Tooltip card is placed in the center of the screen (e.g. for general/modal steps).
  center,
}

/// Model defining a single step in the interactive guided walkthrough.
class WalkthroughStep {
  const WalkthroughStep({
    required this.id,
    required this.title,
    required this.description,
    this.targetKey,
    this.getTargetRect,
    this.borderRadius = const BorderRadius.all(Radius.circular(16)),
    this.padding = const EdgeInsets.all(8.0),
    this.tooltipPosition = TooltipPosition.auto,
    this.showArrow = true,
    this.voiceText,
    this.onBeforeStep,
    this.onAfterStep,
    this.allowTargetClick = false,
    this.badgeText,
    this.deepDivePrompt,
    this.deepDiveButtonLabel,
    this.deepDiveIcon,
    this.onDeepDive,
    this.extraData,
  });

  /// Unique step identifier.
  final String id;

  /// Feature title displayed in the tooltip card.
  final String title;

  /// Descriptive explanation of the feature, business logic, and user actions.
  final String description;

  /// GlobalKey of the target widget to highlight with the spotlight.
  final GlobalKey? targetKey;

  /// Optional custom callback returning target Rect when no GlobalKey is available.
  final Rect? Function(BuildContext context)? getTargetRect;

  /// Rounded corner radius of the spotlight cutout.
  final BorderRadius borderRadius;

  /// Extra padding around the target widget for the spotlight cutout.
  final EdgeInsets padding;

  /// Preferred positioning of the tooltip relative to the target.
  final TooltipPosition tooltipPosition;

  /// Whether to render an arrow pointing from the tooltip to the spotlight.
  final bool showArrow;

  /// Custom narration text for voice guidance. If null, defaults to '$title. $description'.
  final String? voiceText;

  /// Callback executed immediately before navigating into this step (e.g. scrolling, opening drawer).
  final FutureOr<void> Function()? onBeforeStep;

  /// Callback executed immediately after completing or leaving this step.
  final FutureOr<void> Function()? onAfterStep;

  /// Whether user taps inside the highlighted spotlight pass through to the underlying widget.
  final bool allowTargetClick;

  /// Optional override for the status badge text.
  final String? badgeText;

  /// Optional callout prompt for deep dive exploration.
  final String? deepDivePrompt;

  /// Optional label for the deep dive action button (e.g. 'Explore Deliveries in Depth (3 min)').
  final String? deepDiveButtonLabel;

  /// Optional icon for the deep dive action button (defaults to Icons.search_rounded).
  final IconData? deepDiveIcon;

  /// Optional callback executed when user clicks on deep dive button.
  final VoidCallback? onDeepDive;

  /// Arbitrary metadata for custom behaviors.
  final Map<String, dynamic>? extraData;

  /// Whether this step has a Deep Dive CTA card attached.
  bool get hasDeepDive =>
      deepDivePrompt != null &&
      deepDivePrompt!.trim().isNotEmpty &&
      deepDiveButtonLabel != null &&
      deepDiveButtonLabel!.trim().isNotEmpty;

  /// Resolved voice narration text.
  String get resolvedVoiceText {
    if (voiceText != null && voiceText!.trim().isNotEmpty) {
      return voiceText!.trim();
    }
    return '$title. $description';
  }
}
