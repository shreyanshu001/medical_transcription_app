import 'package:dio/dio.dart';
import 'auth_service.dart';

class ApiService {
  final AuthService authService;
  late Dio _dio;

  ApiService({required this.authService}) {
    _dio = authService.getDioClient();
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await authService.getToken();
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
        onError: (error, handler) {
          print('API Error: ${error.message}');
          return handler.next(error);
        },
      ),
    );
  }

  Future<List<dynamic>> getPatients(String userId) async {
    try {
      final response = await _dio.get('/v1/patients?userId=$userId');
      return response.data ?? [];
    } catch (e) {
      print('Error fetching patients: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getPatientDetails(String patientId) async {
    try {
      final response = await _dio.get('/v1/patient-details/$patientId');
      return response.data ?? {};
    } catch (e) {
      print('Error fetching patient details: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> addPatient(
    String userId,
    String name,
    Map<String, dynamic> meta,
  ) async {
    try {
      final response = await _dio.post(
        '/v1/add-patient-ext',
        data: {
          'user_id': userId,
          'name': name,
          'meta': meta,
        },
      );
      return response.data ?? {};
    } catch (e) {
      print('Error adding patient: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> uploadSession(
    String userId,
    String patientId,
    String templateId,
  ) async {
    try {
      final response = await _dio.post(
        '/v1/upload-session',
        data: {
          'user_id': userId,
          'patient_id': patientId,
          'template_id': templateId,
        },
      );
      return response.data ?? {};
    } catch (e) {
      print('Error creating upload session: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getPresignedUrl(String sessionId, int seqNo) async {
    try {
      final response = await _dio.post(
        '/v1/get-presigned-url',
        data: {'sessionId': sessionId, 'seqNo': seqNo},
      );
      return response.data ?? {};
    } catch (e) {
      print('Error getting presigned URL: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> uploadChunk(
    String presignedUrl,
    List<int> audioData,
  ) async {
    try {
      final response = await _dio.put(
        presignedUrl,
        data: audioData,
        options: Options(
          contentType: 'application/octet-stream',
          responseType: ResponseType.json,
        ),
      );
      return response.data ?? {};
    } catch (e) {
      print('Error uploading chunk: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> notifyChunkUploaded(
    String sessionId,
    int seqNo,
    String checksum,
  ) async {
    try {
      final response = await _dio.post(
        '/v1/notify-chunk-uploaded',
        data: {
          'sessionId': sessionId,
          'seqNo': seqNo,
          'checksum': checksum,
        },
      );
      return response.data ?? {};
    } catch (e) {
      print('Error notifying chunk upload: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getUploadedChunks(String sessionId) async {
    try {
      final response = await _dio.get('/v1/session/$sessionId/uploaded-chunks');
      return response.data ?? {};
    } catch (e) {
      print('Error getting uploaded chunks: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> finalizeSession(
    String sessionId,
    int totalChunks,
  ) async {
    try {
      final response = await _dio.post(
        '/v1/session/$sessionId/finalize',
        data: {'totalChunks': totalChunks},
      );
      return response.data ?? {};
    } catch (e) {
      print('Error finalizing session: $e');
      rethrow;
    }
  }

  Future<List<dynamic>> getSessions(String userId) async {
    try {
      final response = await _dio.get('/v1/all-session?userId=$userId');
      return response.data ?? [];
    } catch (e) {
      print('Error fetching sessions: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getTemplate(String userId) async {
    try {
      final response =
          await _dio.get('/v1/fetch-default-template-ext?userId=$userId');
      return response.data ?? {};
    } catch (e) {
      print('Error fetching template: $e');
      rethrow;
    }
  }

  Future<String> getToken() async {
    return await authService.getToken() ?? '';
  }

  Future<Map<String, dynamic>> getSessionChunks(String sessionId) async {
    try {
      final response = await _dio.get('/v1/session/$sessionId/chunks');
      return response.data ?? {};
    } catch (e) {
      print('Error fetching session chunks: $e');
      rethrow;
    }
  }
}
