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

  final List<String> chatHistory = [
    'Math lesson help',
    'Biology chapter 3',
    'English reading practice',
  ];

  final TextEditingController _textController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final AudioPlayer _audioPlayer = AudioPlayer();
  final Dio _dio = Dio();
  final AudioRecorder _recorder = AudioRecorder();

  bool _isListening = false;
  bool _isLoading = false;
  String? _chatId;
  String? _authToken;
  String _documentName = '';
  String _intent = '';
  String? _lastPickedDocumentName;

  static const String _apiBaseUrl = 'http://10.246.107.6:5000';
  static const String _transcribeEndpointPath = '/api/Speech/transcribe';
  static const String _textIntentEndpointPath = '';

  String get _transcribeUrl => '$_apiBaseUrl$_transcribeEndpointPath';
  String get _textIntentUrl => '$_apiBaseUrl$_textIntentEndpointPath';

  @override
  void initState() {
    super.initState();
    _documentName = widget.documentName;
    _intent = widget.intent;
    _chatId = widget.chatId;
    _authToken = widget.authToken;

    print('NAVIGATION -> intent: $_intent document: $_documentName');
    if (widget.documentId != null && _documentName.isNotEmpty) {
      _lastPickedDocumentName = _documentName;
      _addMessage('user', 'Uploaded file: $_documentName');
    }
    _loadAuthToken();
  }

  Future<void> _loadAuthToken() async {
    if ((_authToken ?? '').isNotEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('accessToken');
    if ((token ?? '').isNotEmpty) {
      setState(() => _authToken = token);
    }
  }

  @override
  void dispose() {
    _textController.dispose();
    _scrollController.dispose();
    _audioPlayer.dispose();
    _recorder.dispose();
    super.dispose();
  }

  void _addMessage(String sender, String text) {
    setState(() {
      messages.add({'sender': sender, 'text': text});
    });
    _scrollToBottom();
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

  Future<void> _toggleListening() async {
    if (_isListening) {
      final audioPath = await _recorder.stop();
      setState(() => _isListening = false);

      if (audioPath == null || audioPath.isEmpty) return;
      final audioFile = File(audioPath);
      if (!await audioFile.exists()) {
        print('ERROR -> Audio file not found: $audioPath');
        _addMessage('assistant', 'No audio captured. Please try again.');
        return;
      }
      final audioSize = await audioFile.length();
      if (audioSize == 0) {
        print('ERROR -> Audio file is empty');
        _addMessage('assistant', 'No audio captured. Please try again.');
        return;
      }

      _addMessage('user', 'Voice message sent');
      await _sendTranscribeRequest(audioPath: audioPath);
      return;
    }

    final permissionStatus = await Permission.microphone.status;
    if (!permissionStatus.isGranted) {
      final result = await Permission.microphone.request();
      if (!result.isGranted) {
        print('ERROR -> Microphone permission not granted');
        _addMessage('assistant', 'Microphone permission is required.');
        return;
      }
    }

    final hasPermission = await _recorder.hasPermission();
    if (!hasPermission) {
      print('ERROR -> Recorder permission check failed');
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

    setState(() => _isListening = true);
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
      print('DOCUMENT PICKED -> $_documentName');
      _addMessage('assistant', 'Selected document: $_documentName');

      await _handleSend(
        text: 'open document $_documentName',
        overrideIntent: 'open_document',
      );
    } catch (e, stackTrace) {
      print('ERROR -> $e $stackTrace');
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
    print('TEXT INPUT -> intent: ${overrideIntent ?? _intent} document: $resolvedDocument');

    _addMessage('assistant', 'Text received. Press the mic to send your request.');
  }

  int? _tryParseInt(String? value) {
    if (value == null || value.isEmpty) return null;
    return int.tryParse(value);
  }

  Future<void> _sendTranscribeRequest({required String audioPath}) async {
    print('REQUEST BODY -> multipart (AudioFile, ChatId, DocumentId)');

    final token = _authToken ?? widget.authToken;
    if ((token ?? '').isEmpty) {
      print('ERROR -> Missing auth token');
      _addMessage('assistant', 'Please log in to continue.');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final audioFile = File(audioPath);
      if (!await audioFile.exists()) {
        print('ERROR -> Audio file not found before upload');
        _addMessage('assistant', 'No audio captured. Please try again.');
        return;
      }
      final audioSize = await audioFile.length();
      if (audioSize == 0) {
        print('ERROR -> Audio file is empty before upload');
        _addMessage('assistant', 'No audio captured. Please try again.');
        return;
      }

      final fileName = audioPath.split(Platform.pathSeparator).last;
      final chatIdInt = _tryParseInt(_chatId);
      final formData = FormData.fromMap({
        if (chatIdInt != null) 'ChatId': chatIdInt.toString(),
        if (widget.documentId != null) 'DocumentId': widget.documentId.toString(),
        'AudioFile': await MultipartFile.fromFile(
          audioPath,
          filename: fileName,
          contentType: MediaType('audio', 'wav'),
        ),
      });

      final headers = <String, dynamic>{
        'Accept': 'application/json, audio/mpeg, audio/wav',
      };
      headers['Authorization'] = 'Bearer $token';

      final response = await _dio.post(
        _transcribeUrl,
        data: formData,
        options: Options(
          headers: headers,
          responseType: ResponseType.bytes,
          validateStatus: (status) => status != null && status < 500,
        ),
      );

      print('STATUS -> ${response.statusCode}');

      final contentType = response.headers.value('content-type') ?? '';
      final rawBytes = response.data is List<int>
          ? Uint8List.fromList(response.data as List<int>)
          : Uint8List(0);

      if (rawBytes.isEmpty) {
        print('RESPONSE EMPTY -> no data returned');
        _addMessage('assistant', 'No response received. Please try again.');
        return;
      }

      if (response.statusCode == 400) {
        final responseText = utf8.decode(rawBytes);
        debugPrint('400 BAD REQUEST -> $responseText');
        try {
          final errorJson = jsonDecode(responseText) as Map<String, dynamic>;
          debugPrint('RESPONSE JSON -> $errorJson');
          _addMessage('assistant', errorJson['message']?.toString() ?? errorJson['error']?.toString() ?? 'Bad request.');
        } catch (e) {
          debugPrint('JSON PARSE ERROR -> $e');
          _addMessage('assistant', 'Bad request: $responseText');
        }
        return;
      }

      if (contentType.contains('application/json')) {
        final jsonText = utf8.decode(rawBytes);
        if (jsonText.trim().isEmpty) {
          print('RESPONSE EMPTY -> JSON body is empty');
          _addMessage('assistant', 'No response received. Please try again.');
          return;
        }
        final jsonData = jsonDecode(jsonText) as Map<String, dynamic>;
        print('RESPONSE JSON -> $jsonData');
        _intent = jsonData['intent']?.toString() ?? _intent;
        _documentName = jsonData['documentName']?.toString() ?? _documentName;
        if (jsonData['chatId'] != null) {
          _chatId = jsonData['chatId'].toString();
        }

        final responseText =
            jsonData['message']?.toString() ?? jsonData['sttText']?.toString();
        _addMessage('assistant', responseText ?? 'Request completed.');
        return;
      }

      if (contentType.contains('audio/')) {
        print('AUDIO RECEIVED -> saving and playing');
        await _handleAudioResponse(rawBytes);
        _addMessage('assistant', 'Audio response received');
        return;
      }

      _addMessage('assistant', 'Unexpected response type: $contentType');
    } catch (e, stackTrace) {
      print('ERROR -> $e $stackTrace');
      _addMessage('assistant', 'Something went wrong.');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _sendTextIntentRequest({
    required String sttText,
    required String intent,
    required String documentName,
  }) async {
    if (_textIntentEndpointPath.isEmpty) {
      print('ERROR -> Text endpoint is not configured');
      _addMessage('assistant', 'Text input is not configured on the server yet.');
      return;
    }

    final requestBody = {
      'sttText': sttText,
      'intent': intent,
      'documentName': documentName,
      'chatId': _chatId,
      if (widget.documentId != null) 'documentId': widget.documentId,
    };

    print('REQUEST BODY -> $requestBody');

    setState(() => _isLoading = true);

    try {
      final headers = <String, dynamic>{
        'Content-Type': 'application/json',
      };
      if ((widget.authToken ?? '').isNotEmpty) {
        headers['Authorization'] = 'Bearer ${widget.authToken}';
      }

      final response = await _dio.post(
        _textIntentUrl,
        data: jsonEncode(requestBody),
        options: Options(
          headers: headers,
          responseType: ResponseType.bytes,
          validateStatus: (status) => status != null && status < 500,
        ),
      );

      print('STATUS -> ${response.statusCode}');

      final contentType = response.headers.value('content-type') ?? '';
      final rawBytes = response.data is List<int>
          ? Uint8List.fromList(response.data as List<int>)
          : Uint8List(0);

      if (response.statusCode == 400) {
        final errorJson = jsonDecode(utf8.decode(rawBytes)) as Map<String, dynamic>;
        print('RESPONSE JSON -> $errorJson');
        _addMessage('assistant', errorJson['error']?.toString() ?? 'Error');
        return;
      }

      if (contentType.contains('application/json')) {
        final jsonData = jsonDecode(utf8.decode(rawBytes)) as Map<String, dynamic>;
        print('RESPONSE JSON -> $jsonData');
        if (jsonData['chatId'] != null) {
          _chatId = jsonData['chatId'].toString();
        }
        final responseText =
            jsonData['message']?.toString() ?? jsonData['text']?.toString();
        _addMessage('assistant', responseText ?? 'Document opened.');
        return;
      }

      if (contentType.contains('audio/')) {
        print('AUDIO RECEIVED -> saving and playing');
        await _handleAudioResponse(rawBytes);
        _addMessage('assistant', 'Audio response received');
        return;
      }

      _addMessage('assistant', 'Unexpected response type: $contentType');
    } catch (e, stackTrace) {
      print('ERROR -> $e $stackTrace');
      _addMessage('assistant', 'Something went wrong.');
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
              ...chatHistory.map(
                    (chat) => ListTile(
                  leading: const Icon(Icons.chat_bubble_outline),
                  title: Text(chat),
                  onTap: () {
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
                    Container(
                      constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(context).size.width * 0.75,
                      ),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey.shade300),
                        borderRadius: BorderRadius.circular(8),
                        color: Colors.white,
                      ),
                      child: Text(
                        message['text'] ?? '',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w600,
                          height: 1.35,
                        ),
                      ),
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
              padding: const EdgeInsets.all(12),
              child: Column(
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
                  InkWell(
                    onTap: _toggleListening,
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
                          Icon(_isListening ? Icons.mic : Icons.mic_none, size: 30),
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
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
