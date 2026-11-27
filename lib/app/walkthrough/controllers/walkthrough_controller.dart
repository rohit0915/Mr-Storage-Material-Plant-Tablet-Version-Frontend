import 'dart:async';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/shared_pref_service.dart';
import '../models/walkthrough_step.dart';
import '../services/walkthrough_voice_service.dart';

/// Reactive Controller managing the walkthrough step sequence, target calculation,
/// auto-scrolling, morphing animations, voice narration, and persistence.
class WalkthroughController with ChangeNotifier {
  WalkthroughController({
    required this.steps,
    required TickerProvider vsync,
    WalkthroughVoiceService? voiceService,
    this.onTourFinished,
    this.onTourDismissed,
  })  : _vsync = vsync,
        voiceService = voiceService ?? WalkthroughVoiceService() {
    _animationController = AnimationController(
      vsync: _vsync,
      duration: const Duration(milliseconds: 380),
    );

    _curvedAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOutCubic,
    );

    this.voiceService.addListener(_onVoiceServiceUpdated);
  }

  final List<WalkthroughStep> steps;
  final TickerProvider _vsync;
  final WalkthroughVoiceService voiceService;
  final VoidCallback? onTourFinished;
  final VoidCallback? onTourDismissed;

  late final AnimationController _animationController;
  late final CurvedAnimation _curvedAnimation;

  AnimationController get animationController => _animationController;
  CurvedAnimation get curvedAnimation => _curvedAnimation;

  int _currentStepIndex = 0;
  bool _isTourActive = false;
  bool _isNavigating = false;

  Rect? _currentTargetRect;
  Rect? _previousTargetRect;
  BorderRadius _currentTargetRadius = const BorderRadius.all(Radius.circular(16));
  BorderRadius _previousTargetRadius = const BorderRadius.all(Radius.circular(16));

  int get currentStepIndex => _currentStepIndex;
  int get totalSteps => steps.length;
  bool get isTourActive => _isTourActive;
  bool get isFirstStep => _currentStepIndex == 0;
  bool get isLastStep => _currentStepIndex >= steps.length - 1;

  WalkthroughStep? get currentStep =>
      (steps.isNotEmpty && _currentStepIndex < steps.length) ? steps[_currentStepIndex] : null;

  Rect? get currentTargetRect => _currentTargetRect;
  Rect? get previousTargetRect => _previousTargetRect;
  BorderRadius get currentTargetRadius => _currentTargetRadius;
  BorderRadius get previousTargetRadius => _previousTargetRadius;

  static const String _completedKey = 'has_completed_plant_walkthrough';

  void _onVoiceServiceUpdated() {
    notifyListeners();
  }

  /// Start the walkthrough from the specified step.
  Future<void> start({int initialIndex = 0}) async {
    if (steps.isEmpty) return;
    _isTourActive = true;
    _currentStepIndex = initialIndex.clamp(0, steps.length - 1);
    notifyListeners();

    await _activateStep(_currentStepIndex);
  }

  /// Navigate to a specific step.
  Future<void> goToStep(int index) async {
    if (!_isTourActive || _isNavigating || index < 0 || index >= steps.length) return;
    _isNavigating = true;

    // Execute onAfterStep of current step
    final previousStep = currentStep;
    if (previousStep?.onAfterStep != null) {
      try {
        await previousStep!.onAfterStep!();
      } catch (_) {}
    }

    _currentStepIndex = index;
    notifyListeners();

    await _activateStep(index);
    _isNavigating = false;
  }

  /// Navigate to the next step or complete tour.
  Future<void> next() async {
    if (isLastStep) {
      await finish();
    } else {
      await goToStep(_currentStepIndex + 1);
    }
  }

  /// Navigate to the previous step.
  Future<void> previous() async {
    if (!isFirstStep) {
      await goToStep(_currentStepIndex - 1);
    }
  }

  /// Skip/Close walkthrough.
  Future<void> skip() async {
    _cleanupTour();
    await _markCompleted();
    onTourDismissed?.call();
    notifyListeners();
  }

  /// Successfully complete walkthrough.
  Future<void> finish() async {
    _cleanupTour();
    await _markCompleted();
    onTourFinished?.call();
    notifyListeners();
  }

  Future<void> _markCompleted() async {
    try {
      if (Get.isRegistered<SharedPrefService>()) {
        await Get.find<SharedPrefService>().setWalkthroughCompleted(true);
      } else {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_completedKey, true);
      }
    } catch (_) {}
  }

  void _cleanupTour() {
    _isTourActive = false;
    voiceService.stop();
    _currentTargetRect = null;
    _previousTargetRect = null;
  }

  /// Recalculate and update current target rect (e.g. on scroll or orientation change).
  void refreshTargetRect() {
    if (!_isTourActive || currentStep == null) return;
    final rect = _calculateTargetRect(currentStep!);
    if (rect != _currentTargetRect) {
      _currentTargetRect = rect;
      notifyListeners();
    }
  }

  Future<void> _activateStep(int index) async {
    final step = steps[index];

    // Execute optional beforeStep hook
    if (step.onBeforeStep != null) {
      try {
        await step.onBeforeStep!();
        // Allow widget tree to settle after any layout changes
        await Future<void>.delayed(const Duration(milliseconds: 120));
      } catch (_) {}
    }

    // Scroll widget into view if in a Scrollable
    final targetContext = step.targetKey?.currentContext;
    if (targetContext != null && targetContext.mounted) {
      try {
        await Scrollable.ensureVisible(
          targetContext,
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeInOut,
          alignment: 0.35,
        );
        // Wait a frame for layout to settle after scroll
        await Future<void>.delayed(const Duration(milliseconds: 80));
      } catch (_) {}
    }

    // Record previous position for smooth morphing animation
    _previousTargetRect = _currentTargetRect;
    _previousTargetRadius = _currentTargetRadius;

    // Calculate new target position
    _currentTargetRect = _calculateTargetRect(step);
    _currentTargetRadius = step.borderRadius;

    // Run smooth morphing animation
    _animationController.reset();
    _animationController.forward();

    // Trigger voice narration for the new step
    voiceService.speak(step.resolvedVoiceText);

    notifyListeners();

    // If targetRect is not immediately found (e.g. data still loading or shimmer active),
    // poll at short intervals so the spotlight snaps on as soon as the widget renders.
    if (_currentTargetRect == null && step.targetKey != null) {
      for (int i = 0; i < 8; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 250));
        if (!_isTourActive || _currentStepIndex != index) return;
        final rect = _calculateTargetRect(step);
        if (rect != null) {
          _currentTargetRect = rect;
          _animationController.reset();
          _animationController.forward();
          notifyListeners();
          break;
        }
      }
    }
  }

  Rect? _calculateTargetRect(WalkthroughStep step) {
    // 1. Resolve context from targetKey
    final targetContext = step.targetKey?.currentContext;

    // 2. Check custom rect callback first
    if (step.getTargetRect != null && targetContext != null && targetContext.mounted) {
      final customRect = step.getTargetRect!(targetContext);
      if (customRect != null) {
        return customRect.inflate(step.padding.top);
      }
    }

    if (targetContext == null || !targetContext.mounted) return null;

    final renderBox = targetContext.findRenderObject() as RenderBox?;
    if (renderBox == null || !renderBox.hasSize) return null;

    final position = renderBox.localToGlobal(Offset.zero);
    final size = renderBox.size;

    return Rect.fromLTWH(
      position.dx - step.padding.left,
      position.dy - step.padding.top,
      size.width + step.padding.horizontal,
      size.height + step.padding.vertical,
    );
  }

  @override
  void dispose() {
    voiceService.removeListener(_onVoiceServiceUpdated);
    voiceService.stop();
    _animationController.dispose();
    super.dispose();
  }
}
