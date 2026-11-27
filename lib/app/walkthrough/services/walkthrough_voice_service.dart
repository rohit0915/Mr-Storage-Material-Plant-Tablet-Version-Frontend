import 'dart:async';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../services/shared_pref_service.dart';

/// State of voice narration for the guided tour.
enum VoiceNarrationState {
  /// Voice narration is turned off by user.
  disabled,

  /// Voice guidance is enabled but not currently speaking.
  idle,

  /// Voice guidance is actively speaking current step text.
  speaking,

  /// Narration of current step has completed.
  finished,
}

/// Service managing audible text-to-speech (TTS) voice narration for the walkthrough.
/// Uses [FlutterTts] for real device audio playback and handles start, stop, pause,
/// language, volume, speech rate, and completion callbacks.
class WalkthroughVoiceService with ChangeNotifier {
  WalkthroughVoiceService() {
    _initFromStorage();
    _initTts();
  }

  final FlutterTts _flutterTts = FlutterTts();
  bool _isTtsInitialized = false;
  bool _isVoiceEnabled = true;
  bool _isDisposed = false;
  VoiceNarrationState _narrationState = VoiceNarrationState.idle;
  Timer? _narrationTimer;
  String? _currentlySpeakingText;

  bool get isVoiceEnabled => _isVoiceEnabled;
  bool get isDisposed => _isDisposed;
  VoiceNarrationState get narrationState => _narrationState;
  String? get currentlySpeakingText => _currentlySpeakingText;

  static const String _voicePrefKey = 'walkthrough_voice_enabled';

  Future<void> _initFromStorage() async {
    try {
      if (Get.isRegistered<SharedPrefService>()) {
        _isVoiceEnabled = Get.find<SharedPrefService>().isWalkthroughVoiceEnabled();
      } else {
        final prefs = await SharedPreferences.getInstance();
        _isVoiceEnabled = prefs.getBool(_voicePrefKey) ?? true;
      }
      _narrationState = _isVoiceEnabled ? VoiceNarrationState.idle : VoiceNarrationState.disabled;
      notifyListeners();
    } catch (_) {
      _isVoiceEnabled = true;
      _narrationState = VoiceNarrationState.idle;
    }
  }

  Future<void> _initTts() async {
    try {
      await _flutterTts.awaitSpeakCompletion(true);

      // Select Google TTS engine if available on Android
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
        try {
          final engines = await _flutterTts.getEngines;
          if (engines is List && engines.contains('com.google.android.tts')) {
            await _flutterTts.setEngine('com.google.android.tts');
          }
        } catch (_) {}
      }

      // Configure language with fallback
      try {
        final isUsAvailable = await _flutterTts.isLanguageAvailable('en-US');
        if (isUsAvailable == 1 || isUsAvailable == true) {
          await _flutterTts.setLanguage('en-US');
        } else {
          final isInAvailable = await _flutterTts.isLanguageAvailable('en-IN');
          if (isInAvailable == 1 || isInAvailable == true) {
            await _flutterTts.setLanguage('en-IN');
          } else {
            final langs = await _flutterTts.getLanguages;
          if (langs is List && langs.isNotEmpty) {
            await _flutterTts.setLanguage(langs.first.toString());
          }
            
          }
        }
      } catch (_) {
        try {
          await _flutterTts.setLanguage('en-US');
        } catch (_) {}
      }

      await _flutterTts.setSpeechRate(0.5);
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setPitch(1.0);

      _flutterTts.setStartHandler(() {
        _narrationState = VoiceNarrationState.speaking;
        _narrationTimer?.cancel();
        notifyListeners();
      });

      _flutterTts.setCompletionHandler(() {
        _narrationState = VoiceNarrationState.finished;
        _currentlySpeakingText = null;
        _narrationTimer?.cancel();
        notifyListeners();
      });

      _flutterTts.setCancelHandler(() {
        _narrationTimer?.cancel();
        _currentlySpeakingText = null;
        if (_isVoiceEnabled && _narrationState == VoiceNarrationState.speaking) {
          _narrationState = VoiceNarrationState.idle;
          notifyListeners();
        }
      });

      _flutterTts.setErrorHandler((dynamic _) {
        _narrationState = VoiceNarrationState.finished;
        _currentlySpeakingText = null;
        notifyListeners();
      });

      _isTtsInitialized = true;
    } catch (_) {
      _isTtsInitialized = false;
    }
  }

  /// Toggle voice guidance on or off.
  Future<void> toggleVoice() async {
    _isVoiceEnabled = !_isVoiceEnabled;
    await _persistVoicePref(_isVoiceEnabled);

    if (!_isVoiceEnabled) {
      stop();
      _narrationState = VoiceNarrationState.disabled;
    } else {
      _narrationState = VoiceNarrationState.idle;
    }
    notifyListeners();
  }

  /// Explicitly set voice guidance enabled state.
  Future<void> setVoiceEnabled(bool enabled) async {
    if (_isVoiceEnabled == enabled) return;
    _isVoiceEnabled = enabled;
    await _persistVoicePref(_isVoiceEnabled);

    if (!_isVoiceEnabled) {
      stop();
      _narrationState = VoiceNarrationState.disabled;
    } else {
      _narrationState = VoiceNarrationState.idle;
    }
    notifyListeners();
  }

  Future<void> _persistVoicePref(bool enabled) async {
    try {
      if (Get.isRegistered<SharedPrefService>()) {
        await Get.find<SharedPrefService>().setWalkthroughVoiceEnabled(enabled);
      } else {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(_voicePrefKey, enabled);
      }
    } catch (_) {}
  }

  /// Speak the provided step narration text with audible device audio.
  Future<void> speak(String text) async {
    _narrationTimer?.cancel();
    _narrationTimer = null;

    if (!_isVoiceEnabled || text.trim().isEmpty) {
      _narrationState = VoiceNarrationState.disabled;
      notifyListeners();
      return;
    }

    _currentlySpeakingText = text;
    _narrationState = VoiceNarrationState.speaking;
    notifyListeners();

    if (!_isTtsInitialized) {
      await _initTts();
    }

    // 1. Try real device audio playback via FlutterTts
    if (_isTtsInitialized) {
      try {
        await _flutterTts.stop();
        await Future.delayed(const Duration(milliseconds: 60));
        final result = await _flutterTts.speak(text, focus: true);
        if (result == 1) {
          return;
        }
      } catch (e) {
        debugPrint('[WalkthroughVoiceService] FlutterTts speak error: $e');
      }
    }

    // 2. Fallback timer if platform TTS is unavailable or in unit tests
    final wordCount = text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).length;
    final estimatedDurationMs = max(2400, (wordCount * 280));

    _narrationTimer?.cancel();
    _narrationTimer = Timer(Duration(milliseconds: estimatedDurationMs), () {
      _narrationState = VoiceNarrationState.finished;
      _currentlySpeakingText = null;
      notifyListeners();
    });
  }

  /// Stop any active speech immediately.
  void stop() {
    if (_isTtsInitialized) {
      try {
        _flutterTts.stop().catchError((_) {});
      } catch (_) {}
    }
    _narrationTimer?.cancel();
    _narrationTimer = null;
    _currentlySpeakingText = null;
    if (_isVoiceEnabled && _narrationState == VoiceNarrationState.speaking) {
      _narrationState = VoiceNarrationState.idle;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    if (_isTtsInitialized) {
      try {
        _flutterTts.stop().catchError((_) {});
      } catch (_) {}
    }
    _narrationTimer?.cancel();
    _narrationTimer = null;
    super.dispose();
  }
}
