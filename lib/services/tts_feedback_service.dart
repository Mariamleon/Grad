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

  Future<void> scheduleFilePrompt({Duration delay = Duration.zero}) {
    return _schedule(
      category: 'file_prompt',
      phrases: _filePromptPhrases,
      delay: delay,
    );
  }

  Future<void> scheduleFileConfirmation(
    String fileName, {
    Duration delay = Duration.zero,
  }) {
    final phrases = _fileConfirmationTemplates
        .map((t) => t.replaceAll('{name}', fileName))
        .toList();
    return _schedule(
      category: 'file_confirmation',
      phrases: phrases,
      delay: delay,
    );
  }

  Future<void> scheduleFileFound({Duration delay = Duration.zero}) {
    return _schedule(
      category: 'file_found',
      phrases: _fileFoundPhrases,
      delay: delay,
    );
  }

  Future<void> scheduleFileNotFound({Duration delay = Duration.zero}) {
    return _schedule(
      category: 'file_not_found',
      phrases: _fileNotFoundPhrases,
      delay: delay,
    );
  }

  Future<void> scheduleMultipleMatches({Duration delay = Duration.zero}) {
    return _schedule(
      category: 'multiple_matches',
      phrases: _multipleMatchesPhrases,
      delay: delay,
    );
  }

  Future<void> scheduleUploadComplete({Duration delay = Duration.zero}) {
    return _schedule(
      category: 'upload_complete',
      phrases: _uploadCompletePhrases,
      delay: delay,
    );
  }

  Future<void> speakNow(String text) async {
    _ttsQueue = _ttsQueue.then((_) async {
      if (_disposed) return;
      await _ensureTtsConfigured();
      await _setLanguageForText(text);
      await _tts.stop();
      await _tts.speak(text);
    });
    await _ttsQueue;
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

const List<String> _filePromptPhrases = [
  'Say the name of the file you want to upload',
  'Speak the file name now',
  'Tell me the file name you want to send',
  'What file would you like to upload? Say the name',
  'Say the file name and I will find it for you',
];

const List<String> _fileConfirmationTemplates = [
  'Got it. Searching for {name}',
  'Okay, looking for {name}',
  'I heard {name}. Let me find it now',
  'Searching for {name} now',
];

const List<String> _fileFoundPhrases = [
  'I found the file',
  'File found. Uploading now',
  'Got it. The file is ready to upload',
  'Found it. Give me a moment to upload',
];

const List<String> _fileNotFoundPhrases = [
  'I could not find the file. Could you say the name again?',
  'No file found with that name. Please try again',
  'I did not find anything with that name. Say it one more time',
  'File not found. Try a different name',
];

const List<String> _multipleMatchesPhrases = [
  'I found more than one file',
  'There are multiple files with that name',
  'I found several files. Let me read them for you',
];

const List<String> _uploadCompletePhrases = [
  'File uploaded successfully',
  'Done. The file has been uploaded',
  'Upload complete. The file is now in the chat',
  'All set. File uploaded successfully',
];
  'قول اسم الملف اللي تحب تبعته',
  'اتكلم وقولي اسم الملف',
  'قول اسم الملف اللي عايز ترفعه',
  'قولي اسم الملف وانا هجيبهولك',
  'تحب ترفع ملف ايه؟ قولي اسمه',
];

const List<String> _fileConfirmationTemplates = [
  'تمام سمعت {name}',
  'اوكي بدور على {name}',
  'تمام، هجيب {name} دلوقتي',
  'سمعتك، بدور على {name}',
];

const List<String> _fileFoundPhrases = [
  'لقيت الملف',
  'تمام لقيت الملف وهرفعه دلوقتي',
  'الملف موجود، هبعته دلوقتي',
  'لقيته، استنى ثانية وانا ارفعه',
];

const List<String> _fileNotFoundPhrases = [
  'ملقتش الملف، ممكن تقول الاسم تاني؟',
  'مش لاقي الملف ده، جرب تقول الاسم تاني',
  'ملقتش حاجة بالاسم ده، قول الاسم مرة تانية',
  'الملف مش موجود، حاول تاني بإسم تاني',
];

const List<String> _multipleMatchesPhrases = [
  'لقيت اكتر من ملف',
  'في اكتر من ملف بالاسم ده',
  'لقيت كذا ملف، خليني اقولهملك',
];

const List<String> _uploadCompletePhrases = [
  'تم رفع الملف بنجاح',
  'تمام الملف اترفع',
  'خلاص الملف وصل وبقى في المحادثة',
  'اوكي رفعت الملف بنجاح',
];
