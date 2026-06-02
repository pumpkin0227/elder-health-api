import 'package:dio/dio.dart';
import '../models/socratic_models.dart';

class SocraticService {
  static const String baseUrl = 'http://10.0.2.2:8000';
  
  final Dio _dio;

  SocraticService() : _dio = Dio(BaseOptions(
    baseUrl: baseUrl,
    connectTimeout: const Duration(seconds: 10),
    receiveTimeout: const Duration(seconds: 30),
    headers: {
      'Content-Type': 'application/json',
    },
  ));

  Future<StartSessionResponse> startSession({
    required String userId,
    String? originalQuestion,
    String mode = 'symptom_followup',
  }) async {
    try {
      final response = await _dio.post(
        '/api/socratic/start',
        data: {
          'user_id': userId,
          'original_question': originalQuestion,
          'mode': mode,
        },
      );
      
      return StartSessionResponse.fromJson(response.data);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<AnswerResponse> submitAnswer({
    required String sessionId,
    required String answer,
    double? thinkingTime,
  }) async {
    try {
      final response = await _dio.post(
        '/api/socratic/answer',
        data: {
          'session_id': sessionId,
          'answer': answer,
          'thinking_time': thinkingTime,
        },
      );
      
      return AnswerResponse.fromJson(response.data);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<SessionDetailResponse> getSession(String sessionId) async {
    try {
      final response = await _dio.get('/api/socratic/session/$sessionId');
      return SessionDetailResponse.fromJson(response.data);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<List<SessionDetailResponse>> getUserSessions(
    String userId, {
    int limit = 20,
    int offset = 0,
  }) async {
    try {
      final response = await _dio.get(
        '/api/socratic/user/$userId/sessions',
        queryParameters: {
          'limit': limit,
          'offset': offset,
        },
      );
      
      return (response.data as List)
          .map((e) => SessionDetailResponse.fromJson(e))
          .toList();
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<UserContext> getUserContext(String userId) async {
    try {
      final response = await _dio.get('/api/socratic/user-context/$userId');
      return UserContext.fromJson(response.data);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<UserContext> updateUserContext(UserContext context) async {
    try {
      final response = await _dio.post(
        '/api/socratic/user-context',
        data: context.toJson(),
      );
      return UserContext.fromJson(response.data);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<ScreeningQuestionsResponse> getScreeningQuestions(
    String userId, {
    int count = 5,
  }) async {
    try {
      final response = await _dio.post(
        '/api/socratic/screening-questions',
        data: {
          'user_id': userId,
          'count': count,
        },
      );
      return ScreeningQuestionsResponse.fromJson(response.data);
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Future<bool> markSessionPushed(String sessionId) async {
    try {
      await _dio.post(
        '/api/socratic/mark-pushed',
        data: {
          'session_id': sessionId,
        },
      );
      return true;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  Exception _handleError(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return Exception('网络连接超时，请检查网络');
      case DioExceptionType.badResponse:
        final statusCode = e.response?.statusCode;
        final message = e.response?.data?['detail'] ?? '服务器错误';
        return Exception('错误 $statusCode: $message');
      case DioExceptionType.cancel:
        return Exception('请求被取消');
      case DioExceptionType.connectionError:
        return Exception('无法连接到服务器，请检查网络');
      default:
        return Exception('网络错误: ${e.message}');
    }
  }
}
