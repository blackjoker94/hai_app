import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;
import 'package:hai_app/features/chat/data/model/chat_message.dart';
import 'package:hai_app/features/chat/presentation/cubit/chat_state.dart';

class ChatCubit extends Cubit<ChatState> {
  final http.Client _httpClient;
  final bool _ownsHttpClient;
  final String? _apiKeyOverride;
  final Duration _requestTimeout;

  String get _apiKey {
    if (_apiKeyOverride != null) return _apiKeyOverride;
    if (!dotenv.isInitialized) return '';
    final primary = (dotenv.env['GROQ_API_KEY'] ?? '').trim();
    if (primary.isNotEmpty) return primary;
    return (dotenv.env['GROQ_API_KEY2'] ?? '').trim();
  }

  String get _backupApiKey {
    if (_apiKeyOverride != null || !dotenv.isInitialized) return '';
    return (dotenv.env['GROQ_API_KEY2'] ?? '').trim();
  }

  static const _groqEndpoint =
      'https://api.groq.com/openai/v1/chat/completions';
  static const _defaultModel = 'openai/gpt-oss-120b';
  late final String _model = () {
    if (!dotenv.isInitialized) return _defaultModel;
    final configured = (dotenv.env['GROQ_MODEL'] ?? '').trim();
    return configured.isNotEmpty ? configured : _defaultModel;
  }();

  static const _systemPrompt =
      'أنت مساعد ذكي "حي" متخصص في نظام البلاغات الذكية للمشاكل المجتمعية في مصر. '
      'تخصصك هو: القمامة، الفيضانات، وتلف الطرق. '
      'تحدث باللغة العربية العامية المصرية فقط. '
      'ردودك قصيرة، ودودة، ومفيدة ولا تتجاوز ٣ جمل. '
      'إذا سأل المستخدم عن موضوع خارج نطاق البلاغات، أعده بلطف للموضوع الأساسي.';

  final List<Map<String, String>> _conversationHistory = [
    {'role': 'system', 'content': _systemPrompt},
  ];

  final List<ChatMessage> _messages = [];

  ChatCubit({
    http.Client? httpClient,
    String? apiKey,
    Duration requestTimeout = const Duration(seconds: 25),
  })  : _httpClient = httpClient ?? http.Client(),
        _ownsHttpClient = httpClient == null,
        _apiKeyOverride = apiKey,
        _requestTimeout = requestTimeout,
        super(const ChatLoading());

  Future<void> loadChat({String? reportLabel}) async {
    emit(const ChatLoading());
    await Future.delayed(const Duration(milliseconds: 400));
    if (isClosed) return;

    _messages.clear();
    _conversationHistory.removeWhere((m) => m['role'] != 'system');

    //first message in the chat
    _messages.add(const ChatMessage(
      text: '👋 مرحبًا بحضرتك في نظام البلاغات الذكي.\n\n'
          'يسعدني أكون المساعد الخاص بيك، واللي هيساعدك خطوة بخطوة '
          'لتسجيل أي بلاغ أو ملاحظة بشكل سريع وسهل.',
      isUser: false,
      time: 'now',
    ));

    emit(ChatLoaded(
        List.from(_messages), DateTime.now().millisecondsSinceEpoch));

    if (reportLabel != null && reportLabel.isNotEmpty) {
      emit(ChatTyping(
          List.from(_messages), DateTime.now().millisecondsSinceEpoch));

      try {
        final contextPrompt =
            'المستخدم للتو أرسل بلاغ عن مشكلة "$reportLabel" وتم استلامه بنجاح. '
            'اكتب رسالة قصيرة تطمئنه إن البلاغ وصل للجهات المختصة وهيتم النظر فيه، '
            'واسأله إذا كان محتاج مساعدة تانية بخصوص نفس الموضوع. '
            'الرد يكون بالعامية المصرية ومش أكتر من ٣ جمل.';

        _conversationHistory
            .add({'role': 'user', 'content': contextPrompt});

        final reply = await _callGroq();
        if (isClosed) return;

        _conversationHistory
            .add({'role': 'assistant', 'content': reply});

        _messages
            .add(ChatMessage(text: reply, isUser: false, time: _now()));
      } catch (e) {
        if (isClosed) return;
        if (_conversationHistory.isNotEmpty &&
            _conversationHistory.last['role'] == 'user') {
          _conversationHistory.removeLast();
        }
        _messages.add(ChatMessage(
          text: 'تم استلام بلاغك عن "$reportLabel" بنجاح ✅\n'
              'هيتم النظر فيه من الجهات المختصة في أقرب وقت.\n'
              'في حاجة تانية أقدر أساعدك بيها؟',
          isUser: false,
          time: _now(),
        ));
      }

      emit(ChatLoaded(
          List.from(_messages), DateTime.now().millisecondsSinceEpoch));
    }
  }

  Future<void> sendMessage(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    _messages.add(ChatMessage(text: trimmed, isUser: true, time: _now()));
    _conversationHistory.add({'role': 'user', 'content': trimmed});
    emit(ChatTyping(
        List.from(_messages), DateTime.now().millisecondsSinceEpoch));

    try {
      final reply = await _callGroq();
      if (isClosed) return;
      _conversationHistory.add({'role': 'assistant', 'content': reply});
      _messages.add(ChatMessage(text: reply, isUser: false, time: _now()));
      emit(ChatLoaded(
          List.from(_messages), DateTime.now().millisecondsSinceEpoch));
    } catch (e) {
      debugPrint("🔴 Groq Error: $e");
      if (isClosed) return;
      // Roll back the failed user turn so retries do not create consecutive user turns.
      if (_conversationHistory.isNotEmpty &&
          _conversationHistory.last['role'] == 'user') {
        _conversationHistory.removeLast();
      }
      _messages.add(ChatMessage(
        text: 'عذرًا، في مشكلة في الاتصال. حاول تاني بعد شوية.',
        isUser: false,
        time: _now(),
      ));
      emit(ChatLoaded(
          List.from(_messages), DateTime.now().millisecondsSinceEpoch));
    }
  }

  Future<String> _callGroq() async {
    final key = _apiKey;
    if (key.trim().isEmpty) {
      throw Exception('Missing GROQ_API_KEY');
    }

    var response = await _postGroq(key);
    final backupKey = _backupApiKey;
    if ((response.statusCode == 429 || response.statusCode == 401) &&
        backupKey.isNotEmpty &&
        backupKey != key) {
      response = await _postGroq(backupKey);
    }

    if (response.statusCode == 200) {
      final data = jsonDecode(utf8.decode(response.bodyBytes));
      if (data is! Map<String, dynamic>) {
        throw const FormatException('Unexpected Groq response format');
      }
      final choices = data['choices'];
      if (choices is! List || choices.isEmpty) {
        throw const FormatException('Missing choices in Groq response');
      }
      final firstChoice = choices.first;
      final message = firstChoice is Map ? firstChoice['message'] : null;
      final rawContent = message is Map ? message['content'] : null;
      if (rawContent is! String) {
        throw const FormatException('Missing message content in Groq response');
      }

      return rawContent
          .replaceAll(RegExp(r'<think>[\s\S]*?</think>'), '')
          .trim();
    } else {
      debugPrint("🔴 Groq HTTP ${response.statusCode}: ${response.body}");
      throw Exception('Groq API error ${response.statusCode}');
    }
  }

  Future<http.Response> _postGroq(String apiKey) {
    return _httpClient
        .post(
          Uri.parse(_groqEndpoint),
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer $apiKey',
          },
          body: jsonEncode({
            'model': _model,
            'messages': _conversationHistory,
            'max_tokens': 300,
            'temperature': 0.7,
          }),
        )
        .timeout(_requestTimeout);
  }

  @override
  Future<void> close() {
    if (_ownsHttpClient) {
      _httpClient.close();
    }
    return super.close();
  }

  String _now() {
    final t = DateTime.now();
    return '${t.hour}:${t.minute.toString().padLeft(2, '0')}';
  }
}