import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

class TtsFeedbackService {
  TtsFeedbackService(this._tts);

  final FlutterTts _tts;
  final Random _random = Random();
  final Map<String, String> _lastPhrase = {};
  int _token = 0;
  bool _disposed = false;
  Future<void>? _ttsConfigFuture;
  Future<void> _ttsQueue = Future.value();

  static final RegExp _arabicRegex = RegExp(r'[\u0600-\u06FF]');
  static const String _arabicLocale = 'ar-EG';
  static const String _englishLocale = 'en-US';
  static const Duration _defaultDelay = Duration(seconds: 3);

  Future<void> scheduleFileUploadSuccess({Duration delay = _defaultDelay}) {
    return _schedule(
      category: 'file_upload_success',
      phrases: _fileUploadSuccessPhrases,
      delay: delay,
    );
  }

  Future<void> scheduleSpeechNotUnderstood({Duration delay = _defaultDelay}) {
    return _schedule(
      category: 'speech_not_understood',
      phrases: _speechNotUnderstoodPhrases,
      delay: delay,
    );
  }

  Future<void> scheduleProcessingStarted({Duration delay = _defaultDelay}) {
    return _schedule(
      category: 'processing_started',
      phrases: _processingStartedPhrases,
      delay: delay,
    );
  }

  void cancelPending() {
    _token += 1;
    debugPrint('TTS FEEDBACK -> cancel pending');
  }

  void dispose() {
    _disposed = true;
    cancelPending();
  }

  Future<void> _schedule({
    required String category,
    required List<String> phrases,
    required Duration delay,
  }) async {
    if (_disposed) return;
    _token += 1;
    final currentToken = _token;
    debugPrint('TTS FEEDBACK -> schedule $category in ${delay.inSeconds}s');

    await Future.delayed(delay);
    if (_disposed || currentToken != _token) {
      debugPrint('TTS FEEDBACK -> canceled $category');
      return;
    }

    final phrase = _pickPhrase(category, phrases);
    debugPrint('TTS FEEDBACK -> speak $category: $phrase');
    _ttsQueue = _ttsQueue.then((_) async {
      if (_disposed || currentToken != _token) return;
      await _ensureTtsConfigured();
      await _setLanguageForText(phrase);
      await _tts.stop();
      await _tts.speak(phrase);
    });
    await _ttsQueue;
  }

  Future<void> _ensureTtsConfigured() {
    _ttsConfigFuture ??= () async {
      await _tts.setSpeechRate(0.5);
      await _tts.setPitch(1.0);
      await _tts.setVolume(1.0);
      await _tts.awaitSpeakCompletion(true);
    }();
    return _ttsConfigFuture!;
  }

  Future<void> _setLanguageForText(String text) async {
    final locale = _arabicRegex.hasMatch(text) ? _arabicLocale : _englishLocale;
    await _tts.setLanguage(locale);
  }

  String _pickPhrase(String category, List<String> phrases) {
    if (phrases.isEmpty) return '';
    final last = _lastPhrase[category];
    String selection = phrases[_random.nextInt(phrases.length)];
    if (last != null && phrases.length > 1) {
      var attempts = 0;
      while (selection == last && attempts < 5) {
        selection = phrases[_random.nextInt(phrases.length)];
        attempts += 1;
      }
    }
    _lastPhrase[category] = selection;
    return selection;
  }
}

const List<String> _fileUploadSuccessPhrases = [
  'الفايل بتاعك اترفع، قولي اقدر اساعدك ازاي',
  'تمام استلمت الفايل، هنعمل ايه بيه؟',
  'وصلني الفايل بنجاح، قولي محتاج ايه',
  'اوكي الفايل وصل، تحب الخصه ولا احلله؟',
  'تمام كده الفايل بقى عندي، قولي عايز تعمل ايه',
];

const List<String> _speechNotUnderstoodPhrases = [
  'انا مسمعتش الطلب بتاعك ممكن تعيده تاني',
  'الصوت موصلش واضح، ممكن تقولها تاني',
  'مفهمتش قصدك اوي، حاول تعيد الطلب',
  'ممكن تعيد كلامك تاني عشان اسمعك كويس؟',
  'الصوت كان مش واضح شوية، جرب تاني',
];

const List<String> _processingStartedPhrases = [
  'تمام انا سمعت طلبك ووصلني ودلوقتي بشتغل عليه، خليك معايا لحظات بسيطة وهرد عليك',
  'اوكي سمعت وهبدأ اعمل اللي انت عايزه',
  'هبتدي اعمل اللي انت عايزه اديني لحظات بس',
  'تمام فهمت طلبك، ثواني وهجهزلك الرد',
  'وصلني طلبك، هشتغل عليه حالاً',
  'انا شغال دلوقتي على اللي طلبته، استنى عليا ثانية',
  'تمام خليني اظبطهولك وهرد عليك فوراً',
];
