import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:dio/dio.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:record/record.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http_parser/http_parser.dart';
import 'package:viora/services/chat_api_service.dart';

class ChatScreen extends StatefulWidget {
  final String intent;
  final String documentName;
  final int? documentId;
  final String? chatId;
  final String? authToken;

  const ChatScreen({
    super.key,
    required this.intent,
    required this.documentName,
    this.documentId,
    this.chatId,
    this.authToken,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final List<Map<String, String>> messages = [
    {
      'sender': 'assistant',
      'text':
          'Hello! How can I help you with your studies today? I can read your textbooks or explain complex topics in a simple way.'
    },
  ];

  final List<ChatSummary> _chatHistory = [];

  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final AudioPlayer _audioPlayer = AudioPlayer();
  final Dio _dio = Dio();
  final AudioRecorder _recorder = AudioRecorder();
  final ChatApiService _chatApiService = ChatApiService();

  bool _isListening = false;
  bool _isLoading = false;
  bool _isRecordingPaused = false;
  bool _isAudioPaused = false;
  bool _isChatHistoryLoading = false;
  bool _hasLoadedChatHistory = false;
  String? _currentAudioPath;
  String? _chatId;
  String? _authToken;
  String _documentName = '';
  String _intent = '';
  String? _lastPickedDocumentName;

  static const String _apiBaseUrl = 'http://172.20.10.2:5000';
  static const String _transcribeEndpointPath = '/api/Speech/transcribe';
  static const String _ttsEndpointPath = '/api/Speech/tts';

  String get _transcribeUrl => '$_apiBaseUrl$_transcribeEndpointPath';
  String get _ttsUrl => '$_apiBaseUrl$_ttsEndpointPath';

  @override
  void initState() {
    super.initState();
    _documentName = widget.documentName;
    _intent = widget.intent;
    _chatId = widget.chatId;
    _authToken = widget.authToken;

    debugPrint('NAVIGATION -> intent: $_intent document: $_documentName');
    if (widget.documentId != null && _documentName.isNotEmpty) {
      _lastPickedDocumentName = _documentName;
      _addMessage('user', 'Uploaded file: $_documentName');
    }
    _loadAuthToken();
    if ((_authToken ?? '').isNotEmpty) {
      _fetchChatHistory();
    }
  }

  Future<void> _loadAuthToken() async {
    if ((_authToken ?? '').isNotEmpty) {
      _fetchChatHistory();
      return;
    }
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('accessToken');
    if ((token ?? '').isNotEmpty) {
      setState(() => _authToken = token);
      await _fetchChatHistory();
    }
  }

  Future<void> _fetchChatHistory({bool force = false}) async {
    if (!force && (_hasLoadedChatHistory || _isChatHistoryLoading)) return;
    final token = _authToken ?? widget.authToken;
    if ((token ?? '').isEmpty) {
      debugPrint('CHAT HISTORY -> missing auth token');
      return;
    }

    _isChatHistoryLoading = true;
    try {
      final chats = await _chatApiService.fetchAllChats(authToken: token!);
      if (!mounted) return;
      setState(() {
        _chatHistory
          ..clear()
          ..addAll(chats);
      });
    } catch (e, stackTrace) {
      debugPrint('CHAT HISTORY ERROR -> $e $stackTrace');
    } finally {
      _isChatHistoryLoading = false;
      _hasLoadedChatHistory = true;
    }
  }

  Future<void> _refreshChatHistory() async {
    await _fetchChatHistory(force: true);
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    _audioPlayer.dispose();
    _recorder.dispose();
    super.dispose();
  }

  Future<void> _openDocument() async {
    if (_lastPickedDocumentName == null) {
      _addMessage('assistant', 'No document selected.');
      return;
    }

    debugPrint("OPENING FILE -> $_lastPickedDocumentName");

    _addMessage(
      'assistant',
      'Opening $_lastPickedDocumentName...',
    );

    // TODO: add real file viewer or navigation here
  }

  Future<void> _handleIntent(String? intent, Map<String, dynamic> data) async {
    if (intent == null) return;

    debugPrint("INTENT RECEIVED -> $intent");

    switch (intent) {
      case 'open_document':
        await _openDocument();
        break;
    }
  }

  int _addMessage(String sender, String text, {bool triggerTts = true}) {
    final index = messages.length;
    setState(() {
      messages.add({'sender': sender, 'text': text});
    });
    _scrollToBottom();

    if (sender == 'assistant' && triggerTts) {
      _sendTtsRequestForMessage(messageText: text, messageIndex: index);
    }

    if (sender == 'assistant') {
      _refreshChatHistory();
    }

    return index;
  }

  void _scrollToBottom() {
    if (!_scrollController.hasClients) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  Future<String> _saveAudioBytes(Uint8List bytes) async {
    final tempDir = await getTemporaryDirectory();
    final file = File(
      '${tempDir.path}/viora_tts_${DateTime.now().millisecondsSinceEpoch}.mp3',
    );
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  Future<void> _playAudio(String path, {bool restart = false}) async {
    if (restart || _currentAudioPath != path) {
      await _audioPlayer.stop();
      await _audioPlayer.play(DeviceFileSource(path));
      _currentAudioPath = path;
      _isAudioPaused = false;
      debugPrint('PLAY AUDIO');
      return;
    }

    if (_isAudioPaused) {
      await _audioPlayer.resume();
      _isAudioPaused = false;
      debugPrint('PLAY AUDIO');
    } else {
      await _audioPlayer.pause();
      _isAudioPaused = true;
      debugPrint('PAUSE AUDIO');
    }
  }

  Future<void> _restartAudio(String path) async {
    await _audioPlayer.stop();
    await _audioPlayer.play(DeviceFileSource(path));
    _currentAudioPath = path;
    _isAudioPaused = false;
    debugPrint('RESTART AUDIO');
  }

  Future<void> _sendTtsRequestForMessage({
    required String messageText,
    required int messageIndex,
  }) async {
    debugPrint('ASSISTANT TEXT -> $messageText');
    debugPrint('TTS REQUEST -> sending');

    final token = _authToken ?? widget.authToken;
    if ((token ?? '').isEmpty) {
      debugPrint('WARNING -> Missing auth token for TTS');
      return;
    }

    try {
      final response = await _dio.post(
        _ttsUrl,
        data: jsonEncode(messageText),
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'Accept': 'audio/mpeg',
            'Authorization': 'Bearer $token',
          },
          responseType: ResponseType.bytes,
          validateStatus: (status) => status != null && status < 500,
        ),
      );

      debugPrint('TTS STATUS -> ${response.statusCode}');

      final rawBytes = response.data is List<int>
          ? Uint8List.fromList(response.data as List<int>)
          : Uint8List(0);
      if (response.statusCode != 200 || rawBytes.isEmpty) {
        debugPrint('ERROR -> TTS failed');
        return;
      }

      final audioPath = await _saveAudioBytes(rawBytes);
      debugPrint('AUDIO RECEIVED -> saved');

      if (messageIndex < messages.length) {
        setState(() {
          messages[messageIndex]['audioPath'] = audioPath;
        });
      }

      await _playAudio(audioPath, restart: true);
    } catch (e, stackTrace) {
      debugPrint('ERROR -> $e $stackTrace');
    }
  }

  Future<void> _startRecording() async {
    final permissionStatus = await Permission.microphone.status;
    if (!permissionStatus.isGranted) {
      final result = await Permission.microphone.request();
      if (!result.isGranted) {
        debugPrint('ERROR -> Microphone permission not granted');
        _addMessage('assistant', 'Microphone permission is required.');
        return;
      }
    }

    final hasPermission = await _recorder.hasPermission();
    if (!hasPermission) {
      debugPrint('ERROR -> Recorder permission check failed');
      _addMessage('assistant', 'Microphone permission is required.');
      return;
    }

    final tempDir = await getTemporaryDirectory();
    final audioPath =
        '${tempDir.path}/viora_record_${DateTime.now().millisecondsSinceEpoch}.wav';

    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.wav,
        sampleRate: 16000,
        bitRate: 128000,
      ),
      path: audioPath,
    );

    debugPrint('RECORD START');
    setState(() {
      _isListening = true;
      _isRecordingPaused = false;
    });
  }

  Future<void> _pauseRecording() async {
    await _recorder.pause();
    debugPrint('RECORD PAUSE');
    setState(() => _isRecordingPaused = true);
  }

  Future<void> _stopRecordingAndSend() async {
    final audioPath = await _recorder.stop();
    setState(() {
      _isListening = false;
      _isRecordingPaused = false;
    });

    if (audioPath == null || audioPath.isEmpty) return;
    final audioFile = File(audioPath);
    if (!await audioFile.exists()) {
      debugPrint('ERROR -> Audio file not found: $audioPath');
      _addMessage('assistant', 'No audio captured. Please try again.');
      return;
    }
    final audioSize = await audioFile.length();
    if (audioSize == 0) {
      debugPrint('ERROR -> Audio file is empty');
      _addMessage('assistant', 'No audio captured. Please try again.');
      return;
    }

    _addMessage('user', 'Voice message sent');
    debugPrint("STEP 1 → AUDIO RECORDED");
    await _sendTranscribeRequest(audioPath: audioPath);
  }

  Future<void> _restartRecording() async {
    if (_isListening) {
      await _recorder.stop();
    }
    debugPrint('RECORD RESTART');
    await _startRecording();
  }

  Future<void> _toggleListening() async {
    if (_isListening) {
      if (_isRecordingPaused) {
        await _stopRecordingAndSend();
      } else {
        await _pauseRecording();
      }
      return;
    }

    await _startRecording();
  }

  Future<void> _pickDocument() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        allowMultiple: false,
        type: FileType.custom,
        allowedExtensions: ['pdf', 'doc', 'docx', 'txt'],
      );

      if (result == null || result.files.isEmpty) return;
      final selectedFile = result.files.first;
      _documentName = selectedFile.name;
      _lastPickedDocumentName = selectedFile.name;
      debugPrint('DOCUMENT PICKED -> $_documentName');
      _addMessage('assistant', 'Selected document: $_documentName');

      await _handleSend(
        text: 'open document $_documentName',
        overrideIntent: 'open_document',
      );
    } catch (e, stackTrace) {
      debugPrint('ERROR -> $e $stackTrace');
    }
  }

  String _resolveDocumentName(String message) {
    final lower = message.toLowerCase();
    if (_lastPickedDocumentName != null && lower.contains('open file')) {
      final candidate = _lastPickedDocumentName!;
      if (lower.contains(candidate.toLowerCase())) {
        return candidate;
      }
    }
    return _documentName;
  }

  Future<void> _handleSend({String? text, String? overrideIntent}) async {
    final messageText = (text ?? _textController.text).trim();
    if (messageText.isEmpty) return;

    _textController.clear();
    _addMessage('user', messageText);

    final resolvedDocument = _resolveDocumentName(messageText);
    debugPrint(
        'TEXT INPUT -> intent: ${overrideIntent ?? _intent} document: $resolvedDocument');

    _addMessage(
        'assistant', 'Text received. Press the mic to send your request.');
  }

  int? _tryParseInt(String? value) {
    if (value == null || value.isEmpty) return null;
    return int.tryParse(value);
  }

  MediaType _audioContentType(String path) {
    final extension = path.split('.').last.toLowerCase();
    switch (extension) {
      case 'm4a':
        return MediaType('audio', 'mp4');
      case 'mp3':
        return MediaType('audio', 'mpeg');
      case 'aac':
        return MediaType('audio', 'aac');
      case 'wav':
      default:
        return MediaType('audio', 'wav');
    }
  }

  String _responseBytesToText(dynamic data) {
    if (data is List<int>) {
      return utf8.decode(data, allowMalformed: true);
    }
    if (data is String) return data;
    return data?.toString() ?? '';
  }

  Future<void> _sendTranscribeRequest({required String audioPath}) async {
    debugPrint("STEP 2 → TRANSCRIBE START");

    final token = _authToken ?? widget.authToken;
    if ((token ?? '').isEmpty) {
      debugPrint('ERROR -> Missing auth token');
      _addMessage('assistant', 'Please log in to continue.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final audioFile = File(audioPath);
      if (!await audioFile.exists()) {
        debugPrint('ERROR -> Audio file not found before upload');
        _addMessage('assistant', 'No audio captured. Please try again.');
        return;
      }
      final audioSize = await audioFile.length();
      if (audioSize == 0) {
        debugPrint('ERROR -> Audio file is empty before upload');
        _addMessage('assistant', 'No audio captured. Please try again.');
        return;
      }

      final fileName = audioPath.split(Platform.pathSeparator).last;
      final chatIdInt = _tryParseInt(_chatId);
      final formData = FormData.fromMap({
        'Intent': _intent,
        if (_documentName.isNotEmpty) 'DocumentName': _documentName,
        if (chatIdInt != null) 'ChatId': chatIdInt.toString(),
        if (widget.documentId != null)
          'DocumentId': widget.documentId.toString(),
        'AudioFile': await MultipartFile.fromFile(
          audioPath,
          filename: fileName,
          contentType: _audioContentType(audioPath),
        ),
      });

      final headers = <String, dynamic>{
        'Accept': 'application/json, audio/mpeg, audio/wav',
      };
      headers['Authorization'] = 'Bearer $token';

      debugPrint('SENDING REQUEST TO: $_transcribeUrl');
      debugPrint('FIELDS: ${formData.fields}');
      debugPrint('AUDIO FILE -> $fileName ($audioSize bytes)');

      final response = await _dio.post(
        _transcribeUrl,
        data: formData,
        options: Options(
          headers: headers,
          responseType: ResponseType.bytes,
          validateStatus: (status) => status != null && status < 600,
        ),
      );

      debugPrint('STATUS -> ${response.statusCode}');

      if (response.statusCode! >= 500) {
        debugPrint("STOP → API error");
        _addMessage('assistant', 'Server error. Please try again later.',
            triggerTts: false);
        return;
      }

      if (response.statusCode != 200) {
        debugPrint("STOP → Transcribe failed");
        _addMessage('assistant', 'Transcription failed.', triggerTts: false);
        return;
      }

      final contentType = response.headers.value('content-type') ?? '';
      final rawBytes = response.data is List<int>
          ? Uint8List.fromList(response.data as List<int>)
          : Uint8List(0);

      if (rawBytes.isEmpty) {
        debugPrint("STOP → Invalid response from backend");
        _addMessage('assistant', 'No response received. Please try again.');
        return;
      }

      if (contentType.contains('application/json')) {
        final jsonText = utf8.decode(rawBytes);

        if (jsonText.trim().isEmpty) {
          debugPrint('RESPONSE EMPTY');
          _addMessage('assistant', 'No response received.');
          return;
        }

        final jsonData = jsonDecode(jsonText) as Map<String, dynamic>;
        debugPrint('RESPONSE JSON → $jsonData');

        final responseText =
            jsonData['message']?.toString() ?? jsonData['text']?.toString();

        final audioUrl = jsonData['audioUrl']?.toString();

        // STEP 3 → INTENT (JUST LOGGING, NOT USED FOR ROUTING)
        debugPrint("STEP 3 → INTENT DETECTED → ${jsonData['intent']}");

        if (audioUrl != null && audioUrl.isNotEmpty) {
          final audioResponse = await Dio().get<List<int>>(
            audioUrl,
            options: Options(responseType: ResponseType.bytes),
          );

          await _handleAudioResponse(Uint8List.fromList(audioResponse.data!));
          _addMessage('assistant', 'Audio response received',
              triggerTts: false);
          return;
        }

        final text = responseText ?? 'Done';
        final intent = jsonData['intent']?.toString();

        _addMessage('assistant', text);

// handle intent properly
        await _handleIntent(intent, jsonData);
        debugPrint("STEP 5 → RESPONSE RECEIVED");
        debugPrint("STEP 6 → TTS START");
        return;
      }

      if (contentType.contains('audio/')) {
        debugPrint("STEP 5 → RESPONSE RECEIVED");
        await _handleAudioResponse(rawBytes);
        _addMessage('assistant', 'Audio response received', triggerTts: false);
        return;
      }

      _addMessage('assistant', 'Unexpected response type: $contentType');
    } catch (e, stackTrace) {
      debugPrint('ERROR -> $e $stackTrace');
      _addMessage('assistant', 'Something went wrong.', triggerTts: false);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleAudioResponse(Uint8List bytes) async {
    final tempDir = await getTemporaryDirectory();
    final file = File(
      '${tempDir.path}/viora_${DateTime.now().millisecondsSinceEpoch}.mp3',
    );

    await file.writeAsBytes(bytes, flush: true);
    await _audioPlayer.stop();
    await _audioPlayer.play(DeviceFileSource(file.path));
    _currentAudioPath = file.path;
    _isAudioPaused = false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      drawer: Drawer(
        child: SafeArea(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              const Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'Previous Chats',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              ..._chatHistory.map(
                (chat) => ListTile(
                  leading: const Icon(Icons.chat_bubble_outline),
                  title: Text(chat.title.isNotEmpty ? chat.title : 'Chat ${chat.id}'),
                  onTap: () {
                    setState(() => _chatId = chat.id);
                    Navigator.pop(context);
                  },
                ),
              ),
            ],
          ),
        ),
      ),
      appBar: AppBar(
        elevation: 1,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () {
              _refreshChatHistory();
              Scaffold.of(context).openDrawer();
            },
          ),
        ),
        title: const Text(
          'CHAT',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: false,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: messages.length,
              itemBuilder: (context, index) {
                final message = messages[index];
                final isAssistant = message['sender'] == 'assistant';
                final audioPath = message['audioPath'];

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAssistant ? 'ASSISTANT' : 'YOU',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.2,
                        color: Colors.black54,
                      ),
                    ),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () {
                        if (isAssistant &&
                            audioPath != null &&
                            audioPath.isNotEmpty) {
                          _playAudio(audioPath);
                        }
                      },
                      onDoubleTap: () {
                        if (isAssistant &&
                            audioPath != null &&
                            audioPath.isNotEmpty) {
                          _restartAudio(audioPath);
                        }
                      },
                      child: Container(
                        constraints: BoxConstraints(
                          maxWidth: MediaQuery.of(context).size.width * 0.75,
                        ),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(8),
                          color: Colors.white,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              message['text'] ?? '',
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w600,
                                height: 1.35,
                              ),
                            ),

                            if (message['audioPath'] != null)
                              const Padding(
                                padding: EdgeInsets.only(top: 8),
                                child: Icon(Icons.play_circle_fill),
                              ),
                          ],
                        ),                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                );
              },
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.all(12),                child: Column(
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: _isLoading ? null : _pickDocument,
                        icon: const Icon(Icons.attach_file),
                      ),
                      Expanded(
                        child: TextField(
                          controller: _textController,
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => _handleSend(),
                          decoration: const InputDecoration(
                            hintText: 'Type your message',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      _isLoading
                          ? const SizedBox(
                              width: 24,
                              height: 24,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : IconButton(
                              onPressed: _handleSend,
                              icon: const Icon(Icons.send),
                            ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  GestureDetector(
                    onLongPressStart: (_) {
                      if (!_isListening) {
                        _startRecording();
                      }
                    },
                    onLongPressEnd: (_) {
                      if (_isListening) {
                        _stopRecordingAndSend();
                      }
                    },
                    child: InkWell(
                      onTap: _toggleListening,
                      onDoubleTap: _restartRecording,
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          vertical: 20,
                          horizontal: 18,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.black54, width: 1.5),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(_isListening ? Icons.mic : Icons.mic_none,
                                size: 30),
                            const SizedBox(width: 12),
                            Text(
                              _isListening ? 'LISTENING...' : 'PRESS TO SPEAK',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.8,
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
          ),
        ],
      ),
    );
  }
}
