import 'package:dio/dio.dart';

class ChatSummary {
  final String id;
  final String title;
  final String createdAt;

  const ChatSummary({
    required this.id,
    required this.title,
    required this.createdAt,
  });

  factory ChatSummary.fromJson(Map<String, dynamic> json) {
    final rawId = json['chatId'] ?? json['id'] ?? '';
    final rawTitle = json['title'] ?? '';
    final rawCreatedAt = json['createdAt'] ?? '';
    return ChatSummary(
      id: rawId.toString(),
      title: rawTitle.toString(),
      createdAt: rawCreatedAt.toString(),
    );
  }
}

class ChatApiService {
  final Dio _dio;

  static const String _baseUrl = 'http://172.20.10.2:5000';
  static const String _getAllChatsPath = '/api/Chat/GetAllChats';

  ChatApiService({Dio? dio}) : _dio = dio ?? Dio();

  String get _getAllChatsUrl => '$_baseUrl$_getAllChatsPath';

  Future<List<ChatSummary>> fetchAllChats({required String authToken}) async {
    print('GET CHATS -> start');

    final response = await _dio.get(
      _getAllChatsUrl,
      options: Options(
        headers: {
          'Accept': 'application/json',
          'Authorization': 'Bearer $authToken',
        },
        validateStatus: (status) => status != null && status < 500,
      ),
    );

    print('GET CHATS STATUS -> ${response.statusCode}');

    if (response.statusCode != 200) {
      print('GET CHATS ERROR -> ${response.data}');
      return [];
    }

    final data = response.data;
    if (data is List) {
      return data
          .whereType<Map<String, dynamic>>()
          .map(ChatSummary.fromJson)
          .toList();
    }

    return [];
  }
}

