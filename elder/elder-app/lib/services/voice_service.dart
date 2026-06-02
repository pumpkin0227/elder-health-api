import 'dart:async';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:speech_to_text/speech_recognition_result.dart';

enum VoiceServiceState {
  idle,
  listening,
  speaking,
  error,
}

class VoiceService {
  final SpeechToText _speechToText = SpeechToText();
  final FlutterTts _flutterTts = FlutterTts();
  
  bool _isInitialized = false;
  bool _isListening = false;
  bool _isSpeaking = false;
  
  VoiceServiceState _state = VoiceServiceState.idle;
  String _lastRecognizedWords = '';
  double _lastConfidence = 0.0;
  
  VoiceServiceState get state => _state;
  bool get isListening => _isListening;
  bool get isSpeaking => _isSpeaking;
  String get lastRecognizedWords => _lastRecognizedWords;
  double get lastConfidence => _lastConfidence;
  bool get isAvailable => _isInitialized;

  StreamController<VoiceServiceState>? _stateController;
  Stream<VoiceServiceState> get stateStream => _stateController!.stream;

  StreamController<String>? _recognizedWordsController;
  Stream<String> get recognizedWordsStream => _recognizedWordsController!.stream;

  Future<bool> initialize() async {
    if (_isInitialized) return true;

    try {
      _stateController = StreamController<VoiceServiceState>.broadcast();
      _recognizedWordsController = StreamController<String>.broadcast();

      _isInitialized = await _speechToText.initialize(
        onError: (error) {
          _state = VoiceServiceState.error;
          _stateController?.add(_state);
        },
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            _isListening = false;
            _state = VoiceServiceState.idle;
            _stateController?.add(_state);
          }
        },
      );

      await _flutterTts.setLanguage('zh-CN');
      await _flutterTts.setSpeechRate(0.5);
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setPitch(1.0);

      _flutterTts.setStartHandler(() {
        _isSpeaking = true;
        _state = VoiceServiceState.speaking;
        _stateController?.add(_state);
      });

      _flutterTts.setCompletionHandler(() {
        _isSpeaking = false;
        _state = VoiceServiceState.idle;
        _stateController?.add(_state);
      });

      _flutterTts.setErrorHandler((msg) {
        _isSpeaking = false;
        _state = VoiceServiceState.error;
        _stateController?.add(_state);
      });

      return _isInitialized;
    } catch (e) {
      _state = VoiceServiceState.error;
      return false;
    }
  }

  Future<void> startListening({
    Function(String)? onResult,
    Function(String)? onPartialResult,
  }) async {
    if (!_isInitialized) {
      final success = await initialize();
      if (!success) return;
    }

    if (_isListening) {
      await stopListening();
    }

    _state = VoiceServiceState.listening;
    _stateController?.add(_state);

    await _speechToText.listen(
      onResult: (SpeechRecognitionResult result) {
        _lastRecognizedWords = result.recognizedWords;
        _lastConfidence = result.confidence;
        
        _recognizedWordsController?.add(result.recognizedWords);
        
        if (result.finalResult && onResult != null) {
          onResult(result.recognizedWords);
        } else if (onPartialResult != null) {
          onPartialResult(result.recognizedWords);
        }
      },
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 3),
      partialResults: true,
      localeId: 'zh_CN',
      cancelOnError: true,
      listenMode: ListenMode.confirmation,
    );

    _isListening = true;
  }

  Future<void> stopListening() async {
    if (_isListening) {
      await _speechToText.stop();
      _isListening = false;
      _state = VoiceServiceState.idle;
      _stateController?.add(_state);
    }
  }

  Future<void> speak(String text) async {
    if (!_isInitialized) {
      await initialize();
    }

    if (_isSpeaking) {
      await stopSpeaking();
    }

    _state = VoiceServiceState.speaking;
    _stateController?.add(_state);

    await _flutterTts.speak(text);
  }

  Future<void> stopSpeaking() async {
    if (_isSpeaking) {
      await _flutterTts.stop();
      _isSpeaking = false;
      _state = VoiceServiceState.idle;
      _stateController?.add(_state);
    }
  }

  Future<void> pauseSpeaking() async {
    if (_isSpeaking) {
      await _flutterTts.pause();
    }
  }

  Future<void> setSpeechRate(double rate) async {
    await _flutterTts.setSpeechRate(rate.clamp(0.0, 1.0));
  }

  Future<void> setVolume(double volume) async {
    await _flutterTts.setVolume(volume.clamp(0.0, 1.0));
  }

  Future<void> setPitch(double pitch) async {
    await _flutterTts.setPitch(pitch.clamp(0.5, 2.0));
  }

  void dispose() {
    stopListening();
    stopSpeaking();
    _stateController?.close();
    _recognizedWordsController?.close();
  }
}
