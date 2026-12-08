import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:hai_app/features/chat/presentation/cubit/chat_cubit.dart';
import 'package:hai_app/features/chat/presentation/cubit/chat_state.dart';

void main() {
  group('ChatCubit', () {
    test('initial state is ChatLoading', () {
      final cubit = ChatCubit();
      expect(cubit.state, isA<ChatLoading>());
      cubit.close();
    });

    test('loadChat emits ChatLoaded with initial welcome message', () async {
      final cubit = ChatCubit();
      await cubit.loadChat();
      expect(cubit.state, isA<ChatLoaded>());
      final state = cubit.state as ChatLoaded;
      expect(state.messages.length, 1);
      expect(state.messages.first.isUser, isFalse);
      expect(state.messages.first.text, contains('مرحبًا بحضرتك'));
      await cubit.close();
    });

    test('strips think tags from Groq HTTP 200 response', () async {
      final client = MockClient((request) async {
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'choices': [
                {
                  'message': {
                    'content': '<think>\nreasoning\n</think>\nأهلاً بحضرتك في حي',
                  },
                },
              ],
            }),
          ),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final cubit = ChatCubit(httpClient: client, apiKey: 'test-key');
      await cubit.loadChat();
      await cubit.sendMessage('السلام عليكم');

      expect(cubit.state, isA<ChatLoaded>());
      final loaded = cubit.state as ChatLoaded;
      expect(loaded.messages.last.text, 'أهلاً بحضرتك في حي');
      expect(loaded.messages.last.isUser, isFalse);
      await cubit.close();
    });

    test('rolls back failed user turn from conversation history on HTTP 500', () async {
      var callCount = 0;
      List<dynamic>? secondCallMessages;

      final client = MockClient((request) async {
        callCount++;
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        if (callCount == 1) {
          return http.Response('Internal Server Error', 500);
        }
        secondCallMessages = body['messages'] as List<dynamic>;
        return http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'choices': [
                {
                  'message': {'content': 'تم الاستلام'},
                },
              ],
            }),
          ),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        );
      });

      final cubit = ChatCubit(httpClient: client, apiKey: 'test-key');
      await cubit.loadChat();

      await cubit.sendMessage('الرسالة الأولى');
      expect(cubit.state, isA<ChatLoaded>());
      expect((cubit.state as ChatLoaded).messages.last.text, contains('مشكلة في الاتصال'));

      await cubit.sendMessage('الرسالة الثانية');
      expect(cubit.state, isA<ChatLoaded>());
      expect(secondCallMessages, isNotNull);
      final userMessages = secondCallMessages!
          .where((m) => (m as Map)['role'] == 'user')
          .toList();
      expect(userMessages.length, 1);
      expect((userMessages.first as Map)['content'], 'الرسالة الثانية');
      await cubit.close();
    });

    test('handles request timeout cleanly and exits ChatTyping', () async {
      final client = MockClient((request) async {
        await Future.delayed(const Duration(milliseconds: 200));
        return http.Response('{}', 200);
      });

      final cubit = ChatCubit(
        httpClient: client,
        apiKey: 'test-key',
        requestTimeout: const Duration(milliseconds: 20),
      );
      await cubit.loadChat();
      await cubit.sendMessage('اختبار');

      expect(cubit.state, isA<ChatLoaded>());
      expect((cubit.state as ChatLoaded).messages.last.text, contains('مشكلة في الاتصال'));
      await cubit.close();
    });

    test('does not throw StateError if closed while HTTP request is in flight', () async {
      final completer = Completer<http.Response>();
      final client = MockClient((request) => completer.future);

      final cubit = ChatCubit(httpClient: client, apiKey: 'test-key');
      await cubit.loadChat();

      final sendFuture = cubit.sendMessage('مرحبا');
      await cubit.close();

      completer.complete(
        http.Response.bytes(
          utf8.encode(
            jsonEncode({
              'choices': [
                {
                  'message': {'content': 'أهلا'},
                },
              ],
            }),
          ),
          200,
          headers: {'content-type': 'application/json; charset=utf-8'},
        ),
      );
      await sendFuture;
      expect(cubit.isClosed, isTrue);
    });

    test('fails cleanly without hitting network when apiKey is empty', () async {
      var networkCalled = false;
      final client = MockClient((request) async {
        networkCalled = true;
        return http.Response('{}', 200);
      });

      final cubit = ChatCubit(httpClient: client, apiKey: '');
      await cubit.loadChat();
      await cubit.sendMessage('مرحبا');

      expect(networkCalled, isFalse);
      expect(cubit.state, isA<ChatLoaded>());
      expect((cubit.state as ChatLoaded).messages.last.text, contains('مشكلة في الاتصال'));
      await cubit.close();
    });
  });
}
