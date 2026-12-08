import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hai_app/core/network/errors/error_mapper.dart';
import 'package:hai_app/core/network/errors/failure.dart';

void main() {
  final requestOptions = RequestOptions(path: '/test');

  DioException makeResponseException({
    required int statusCode,
    dynamic data,
  }) {
    return DioException(
      requestOptions: requestOptions,
      type: DioExceptionType.badResponse,
      response: Response(
        requestOptions: requestOptions,
        statusCode: statusCode,
        data: data,
      ),
    );
  }

  group('mapDioException', () {
    test('extracts message when badResponse data is a Map', () {
      final failure = mapDioException(
        makeResponseException(statusCode: 400, data: {'message': 'Bad input'}),
      );
      expect(failure, isA<ServerFailure>());
      expect(failure.message, 'Bad input');
    });

    test('does not crash when badResponse data is a plain String or HTML', () {
      final failure = mapDioException(
        makeResponseException(statusCode: 400, data: '<html>Bad Gateway</html>'),
      );
      expect(failure, isA<ServerFailure>());
      expect(failure.message, 'Unexpected server error');
    });

    test('does not crash when badResponse data is a List', () {
      final failure = mapDioException(
        makeResponseException(statusCode: 422, data: ['err1', 'err2']),
      );
      expect(failure, isA<ServerFailure>());
      expect(failure.message, 'Unexpected server error');
    });

    test('maps 401 to UnauthorizedFailure', () {
      final failure = mapDioException(makeResponseException(statusCode: 401));
      expect(failure, isA<UnauthorizedFailure>());
    });

    test('maps 404 and 500 to ServerFailure', () {
      final notFound = mapDioException(makeResponseException(statusCode: 404));
      final serverErr = mapDioException(makeResponseException(statusCode: 500));
      expect(notFound, isA<ServerFailure>());
      expect(serverErr, isA<ServerFailure>());
    });

    test('maps connectionTimeout to TimeoutFailure', () {
      final failure = mapDioException(
        DioException(
          requestOptions: requestOptions,
          type: DioExceptionType.connectionTimeout,
        ),
      );
      expect(failure, isA<TimeoutFailure>());
    });
  });
}
