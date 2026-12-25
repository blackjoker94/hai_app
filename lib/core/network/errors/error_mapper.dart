import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:hai_app/core/network/errors/failure.dart';

Failure mapFirebaseException(FirebaseException e) {
  switch (e.code) {
    case 'permission-denied':
      return const UnauthorizedFailure(
        'ليس لديك صلاحية لتنفيذ هذا الإجراء، يرجى إعادة تسجيل الدخول والمحاولة مرة أخرى',
      );
    case 'unauthenticated':
      return const UnauthorizedFailure(
        'انتهت جلسة تسجيل الدخول، يرجى تسجيل الدخول مرة أخرى',
      );
    case 'unavailable':
      return const NetworkFailure(
        'الخدمة غير متاحة حاليًا، تحقق من اتصالك بالإنترنت',
      );
    case 'deadline-exceeded':
      return const TimeoutFailure(
        'انتهت مهلة الاتصال بالخادم، يرجى المحاولة مرة أخرى',
      );
    case 'not-found':
      return const ServerFailure('البيانات المطلوبة غير موجودة');
    default:
      return const ServerFailure('حدث خطأ في الخادم، يرجى المحاولة لاحقًا');
  }
}

Failure mapDioException(DioException e) {
  if (kDebugMode) {
    debugPrint("🔴 mapDioException called");
    debugPrint("🔴 Exception Type: ${e.type}");
    debugPrint("🔴 Exception Message: ${e.message}");
    debugPrint("🔴 Exception Error: ${e.error}");
    debugPrint("🔴 Response Status: ${e.response?.statusCode}");
    debugPrint("🔴 Response Data: ${e.response?.data}");
  }
  
  switch (e.type) {
    case DioExceptionType.connectionTimeout:
    case DioExceptionType.receiveTimeout:
    case DioExceptionType.sendTimeout:
      return const TimeoutFailure("Connection timeout");

    case DioExceptionType.badResponse:
      final statusCode = e.response?.statusCode;

      if (statusCode == 401) {
        return const UnauthorizedFailure("Unauthorized access");
      }

      if (statusCode == 404) {
        return const ServerFailure("Resource not found");
      }

      if (statusCode != null && statusCode >= 500) {
        return const ServerFailure("Server error");
      }

      final data = e.response?.data;
      final serverMessage = data is Map ? data['message']?.toString() : null;
      return ServerFailure(
        serverMessage ?? "Unexpected server error",
      );

    case DioExceptionType.connectionError:
      debugPrint("🔴 Connection Error - Likely network issue or wrong URL");
      return NetworkFailure(
        "No internet connection. Error: ${e.error ?? e.message ?? 'Unknown'}"
      );

    case DioExceptionType.cancel:
      return const NetworkFailure("Request cancelled");

    case DioExceptionType.unknown:
      debugPrint("🔴 Unknown Error - This usually means:");
      debugPrint("   - Base URL is wrong (localhost won't work on Android)");
      debugPrint("   - No internet permission in AndroidManifest");
      debugPrint("   - HTTP traffic blocked (need cleartext in AndroidManifest)");
      debugPrint("   - Response is not valid JSON");
      
      // Provide more helpful error message
      final errorMsg = e.error?.toString() ?? e.message ?? "Unknown error";
      debugPrint("🔴 Actual error: $errorMsg");
      
      return NetworkFailure(
        "Network error: $errorMsg. Please check your internet connection."
      );

    default:
      return const NetworkFailure("Something went wrong");
  }
}