import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../routes/app_routes.dart';
import '../services/shared_pref_service.dart';
import 'controllers/walkthrough_controller.dart';
import 'models/walkthrough_step.dart';
import 'services/walkthrough_voice_service.dart';
import 'walkthrough_default_steps.dart';
import 'widgets/walkthrough_overlay.dart';
import 'widgets/walkthrough_welcome_dialog.dart';

/// Top-level coordinator for managing, starting, pausing, deep diving, and resuming guided tours.
class WalkthroughManager {
  WalkthroughManager._();

  static final WalkthroughManager instance = WalkthroughManager._();

  final Map<String, List<WalkthroughStep>> _tours = {};
  WalkthroughVoiceService _voiceService = WalkthroughVoiceService();

  WalkthroughVoiceService get voiceService {
    if (_voiceService.isDisposed) {
      _voiceService = WalkthroughVoiceService();
    }
    return _voiceService;
  }

  OverlayEntry? _activeOverlayEntry;
  WalkthroughController? _activeController;
  bool _isWelcomeDialogOpen = false;

  // Stack state for "Explore in Depth" returning to parent tour
  String? _parentTourId;
  int? _parentStepIndex;
  bool _isDeepDiveActive = false;

  bool get isTourActive => _activeOverlayEntry != null && (_activeController?.isTourActive ?? false);
  bool get isDeepDiveActive => _isDeepDiveActive;

  static const String _completedKey = 'has_completed_plant_walkthrough';

  /// Register custom tour steps under a unique tour ID.
  void registerTour(String tourId, List<WalkthroughStep> steps) {
    _tours[tourId] = steps;
  }

  /// Retrieve steps for a tour ID, falling back to default dashboard steps.
  List<WalkthroughStep> getSteps(BuildContext context, String tourId) {
    if (_tours.containsKey(tourId)) {
      return _tours[tourId]!;
    }
    switch (tourId) {
      case 'all_deliveries_module':
        return WalkthroughDefaultSteps.buildDeliveryModuleSteps(context);
      case 'freight_loads_module':
        return WalkthroughDefaultSteps.buildFreightLoadsModuleSteps(context);
      case 'projects_module':
        return WalkthroughDefaultSteps.buildProjectsModuleSteps(context);
      case 'load_planning_module':
        return WalkthroughDefaultSteps.buildLoadPlanningModuleSteps(context);
      case 'shippers_module':
        return WalkthroughDefaultSteps.buildShippersModuleSteps(context);
      case 'qr_labels_module':
        return WalkthroughDefaultSteps.buildQrLabelsModuleSteps(context);
      case 'chat_module':
        return WalkthroughDefaultSteps.buildChatModuleSteps(context);
      case 'default':
      default:
        return WalkthroughDefaultSteps.buildDashboardAndDrawerSteps(context);
    }
  }

  /// Check whether walkthrough has already been completed by user.
  bool isCompleted() {
    try {
      if (Get.isRegistered<SharedPrefService>()) {
        return Get.find<SharedPrefService>().isWalkthroughCompleted();
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Mark walkthrough completed in persistent storage.
  Future<void> markCompleted() async {
    try {
      if (Get.isRegistered<SharedPrefService>()) {
        await Get.find<SharedPrefService>().setWalkthroughCompleted(true);
      } else {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_completedKey, true);
      }
    } catch (_) {}
  }

  /// Reset walkthrough completion status so the tour can run again.
  Future<void> resetWalkthrough() async {
    try {
      if (Get.isRegistered<SharedPrefService>()) {
        await Get.find<SharedPrefService>().resetWalkthrough();
      } else {
        final prefs = await SharedPreferences.getInstance();
        await prefs.remove(_completedKey);
      }
    } catch (_) {}
  }

  /// Estimate the total tour duration in minutes dynamically based on total words and reading/TTS speed.
  static int estimateDurationMinutes(List<WalkthroughStep> steps) {
    if (steps.isEmpty) return 1;
    final totalWords = steps.fold<int>(
      0,
      (sum, step) =>
          sum +
          step.resolvedVoiceText
              .split(RegExp(r'\s+'))
              .where((w) => w.isNotEmpty)
              .length,
    );
    // Average speech / reading speed is ~140 words per minute
    final minutes = (totalWords / 140).ceil();
    return minutes.clamp(1, 15);
  }

  /// Automatically trigger tour on first dashboard load if not previously completed.
  Future<void> checkAutoStart(
    BuildContext context, {
    String tourId = 'default',
    Duration delay = const Duration(milliseconds: 700),
    bool force = false,
  }) async {
    if (!force && (isCompleted() || isTourActive || _isWelcomeDialogOpen)) return;

    await Future<void>.delayed(delay);

    final targetContext = context.mounted ? context : Get.context;
    if (targetContext == null || !targetContext.mounted) return;
    if (!force && isCompleted()) return;
    if (isTourActive || _isWelcomeDialogOpen) return;

    await showWelcomeDialog(
      targetContext,
      tourId: tourId,
    );
  }

  /// Display the welcome modal dialog matching the reference UI.
  Future<void> showWelcomeDialog(
    BuildContext context, {
    String tourId = 'default',
    List<WalkthroughStep>? customSteps,
    String? title,
    String? subtitle,
    int? durationMinutes,
  }) async {
    if (_isWelcomeDialogOpen || isTourActive) return;
    _isWelcomeDialogOpen = true;

    final steps = customSteps ?? getSteps(context, tourId);
    final calculatedMinutes = durationMinutes ?? estimateDurationMinutes(steps);

    await WalkthroughWelcomeDialog.show(
      context,
      title: title,
      subtitle: subtitle,
      durationMinutes: calculatedMinutes,
      voiceService: voiceService,
      onStartTour: () {
        _isWelcomeDialogOpen = false;
        startTour(
          context,
          tourId: tourId,
          customSteps: steps,
          force: true,
          showWelcomeFirst: false,
        );
      },
      onExploreOnOwn: () {
        _isWelcomeDialogOpen = false;
        markCompleted();
      },
    );

    _isWelcomeDialogOpen = false;
  }

  /// Start the step-by-step interactive walkthrough.
  void startTour(
    BuildContext context, {
    String tourId = 'default',
    List<WalkthroughStep>? customSteps,
    bool force = false,
    bool showWelcomeFirst = false,
    int initialStepIndex = 0,
    VoidCallback? onComplete,
    VoidCallback? onDismiss,
  }) {
    if (!force && isCompleted()) return;

    if (showWelcomeFirst) {
      showWelcomeDialog(context, tourId: tourId);
      return;
    }

    dismissTour();

    final steps = customSteps ?? getSteps(context, tourId);
    if (steps.isEmpty) return;

    final overlayState = _findOverlayState(context);
    if (overlayState == null) {
      // If currently mid-route or mid-dialog transition, retry on next frame
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final retryState = _findOverlayState(context);
        if (retryState != null) {
          _insertOverlay(retryState, steps, initialStepIndex, onDismiss, onComplete);
        }
      });
      return;
    }

    _insertOverlay(overlayState, steps, initialStepIndex, onDismiss, onComplete);
  }

  void _insertOverlay(
    OverlayState overlayState,
    List<WalkthroughStep> steps,
    int initialStepIndex,
    VoidCallback? onDismiss,
    VoidCallback? onComplete,
  ) {
    late OverlayEntry entry;

    entry = OverlayEntry(
      builder: (overlayContext) {
        return _WalkthroughOverlayHost(
          steps: steps,
          voiceService: voiceService,
          initialIndex: initialStepIndex,
          onControllerCreated: (controller) {
            _activeController = controller;
          },
          onDismiss: () {
            dismissTour();
            onDismiss?.call();
          },
          onFinished: () {
            dismissTour();
            onComplete?.call();
          },
        );
      },
    );

    _activeOverlayEntry = entry;
    overlayState.insert(entry);
  }

  /// Robust overlay finder that searches the provided context, root navigator,
  /// GetX overlay context, or top-level key without throwing.
  OverlayState? _findOverlayState(BuildContext? context) {
    if (context != null && context.mounted) {
      try {
        final state = Overlay.maybeOf(context, rootOverlay: true);
        if (state != null) return state;
      } catch (_) {}
      try {
        final state = Overlay.maybeOf(context, rootOverlay: false);
        if (state != null) return state;
      } catch (_) {}
    }

    try {
      final overlayCtx = Get.overlayContext;
      if (overlayCtx != null && overlayCtx.mounted) {
        final state = Overlay.maybeOf(overlayCtx, rootOverlay: true) ??
            Overlay.maybeOf(overlayCtx, rootOverlay: false);
        if (state != null) return state;
      }
    } catch (_) {}

    try {
      final state = Get.key.currentState?.overlay;
      if (state != null) return state;
    } catch (_) {}

    try {
      final ctx = Get.context;
      if (ctx != null && ctx.mounted) {
        final state = Overlay.maybeOf(ctx, rootOverlay: true) ??
            Overlay.maybeOf(ctx, rootOverlay: false);
        if (state != null) return state;
      }
    } catch (_) {}

    return null;
  }

  /// Navigate to a module screen and launch its dedicated deep-dive tour.
  /// When that module tour is finished or closed, it navigates back and resumes the parent tour.
  Future<void> exploreModuleInDepth(
    BuildContext context, {
    required String tourId,
    required String targetRoute,
    Map<String, dynamic>? routeArguments,
  }) async {
    // 1. Remember parent tour location
    if (_activeController != null && !_isDeepDiveActive) {
      _parentTourId = 'default';
      _parentStepIndex = (_activeController!.currentStepIndex + 1).clamp(
        0,
        _activeController!.totalSteps - 1,
      );
    }

    _isDeepDiveActive = true;

    // 2. Dismiss active tour overlay
    dismissTour();

    // 3. Navigate to target module
    if (Get.currentRoute != targetRoute) {
      await Get.toNamed(targetRoute, arguments: routeArguments);
    }

    // 4. Wait for screen transition and layout to settle
    await Future<void>.delayed(const Duration(milliseconds: 450));

    final currentContext = Get.context;
    if (currentContext == null || !currentContext.mounted) return;

    // 5. Start the dedicated deep-dive tour
    final moduleSteps = getSteps(currentContext, tourId);

    startTour(
      currentContext,
      tourId: tourId,
      customSteps: moduleSteps,
      force: true,
      onComplete: () {
        _returnFromDeepDive();
      },
      onDismiss: () {
        _returnFromDeepDive();
      },
    );
  }

  /// Returns from a deep-dive module tour back to the parent walkthrough.
  Future<void> _returnFromDeepDive() async {
    if (!_isDeepDiveActive) return;
    _isDeepDiveActive = false;

    final returnStep = _parentStepIndex;
    final parentId = _parentTourId;

    _parentTourId = null;
    _parentStepIndex = null;

    if (parentId == null || returnStep == null) return;

    // Navigate back to Home
    if (Get.currentRoute != AppRoutes.home) {
      Get.offAllNamed(AppRoutes.home);
    }

    await Future<void>.delayed(const Duration(milliseconds: 500));

    final currentContext = Get.context;
    if (currentContext == null || !currentContext.mounted) return;

    // Resume parent tour at returnStep
    startTour(
      currentContext,
      tourId: parentId,
      force: true,
      initialStepIndex: returnStep,
    );
  }

  /// Dismiss and remove active walkthrough overlay.
  void dismissTour() {
    _activeController?.skip();
    _activeController = null;

    _activeOverlayEntry?.remove();
    _activeOverlayEntry?.dispose();
    _activeOverlayEntry = null;
  }
}

/// Internal stateful wrapper providing vsync ticker to [WalkthroughController].
class _WalkthroughOverlayHost extends StatefulWidget {
  const _WalkthroughOverlayHost({
    required this.steps,
    required this.voiceService,
    required this.initialIndex,
    required this.onControllerCreated,
    required this.onDismiss,
    required this.onFinished,
  });

  final List<WalkthroughStep> steps;
  final WalkthroughVoiceService voiceService;
  final int initialIndex;
  final ValueChanged<WalkthroughController> onControllerCreated;
  final VoidCallback onDismiss;
  final VoidCallback onFinished;

  @override
  State<_WalkthroughOverlayHost> createState() => _WalkthroughOverlayHostState();
}

class _WalkthroughOverlayHostState extends State<_WalkthroughOverlayHost>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final WalkthroughController _controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _controller = WalkthroughController(
      steps: widget.steps,
      vsync: this,
      voiceService: widget.voiceService,
      onTourFinished: widget.onFinished,
      onTourDismissed: widget.onDismiss,
    );

    widget.onControllerCreated(_controller);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _controller.start(
          initialIndex: widget.initialIndex,
        );
      }
    });
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _controller.refreshTargetRect();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return WalkthroughOverlay(
      controller: _controller,
      onDismiss: widget.onDismiss,
    );
  }
}
