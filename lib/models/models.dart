class Patient {
  final String id;
  final String userId;
  final String name;
  final Map<String, dynamic> meta;
  final String? createdAt;

  Patient({
    required this.id,
    required this.userId,
    required this.name,
    required this.meta,
    this.createdAt,
  });

  factory Patient.fromJson(Map<String, dynamic> json) {
    return Patient(
      id: json['id'] ?? '',
      userId: json['user_id'] ?? '',
      name: json['name'] ?? '',
      meta: json['meta'] is String
          ? {'age': json['meta']}
          : (json['meta'] ?? {}),
      createdAt: json['created_at'],
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'user_id': userId,
        'name': name,
        'meta': meta,
        'created_at': createdAt,
      };
}

class RecordingSession {
  final String sessionId;
  final String userId;
  final String patientId;
  final String templateId;
  final String status;
  final int uploadedChunks;
  final int totalChunks;
  final String createdAt;

  RecordingSession({
    required this.sessionId,
    required this.userId,
    required this.patientId,
    required this.templateId,
    required this.status,
    this.uploadedChunks = 0,
    this.totalChunks = 0,
    required this.createdAt,
  });

  factory RecordingSession.fromJson(Map<String, dynamic> json) {
    return RecordingSession(
      sessionId: json['sessionId'] ?? json['session_id'] ?? '',
      userId: json['user_id'] ?? '',
      patientId: json['patient_id'] ?? '',
      templateId: json['template_id'] ?? '',
      status: json['status'] ?? 'active',
      uploadedChunks: json['uploadedChunks'] ?? 0,
      totalChunks: json['totalChunks'] ?? 0,
      createdAt: json['created_at'] ?? DateTime.now().toIso8601String(),
    );
  }

  Map<String, dynamic> toJson() => {
        'sessionId': sessionId,
        'user_id': userId,
        'patient_id': patientId,
        'template_id': templateId,
        'status': status,
        'uploadedChunks': uploadedChunks,
        'totalChunks': totalChunks,
        'created_at': createdAt,
      };
}

class UploadedChunks {
  final List<int> chunks;
  final int lastSuccessfulChunk;
  final int totalUploaded;

  UploadedChunks({
    required this.chunks,
    required this.lastSuccessfulChunk,
    required this.totalUploaded,
  });

  factory UploadedChunks.fromJson(Map<String, dynamic> json) {
    final chunksList = json['uploadedChunks'];
    return UploadedChunks(
      chunks: chunksList is List ? List<int>.from(chunksList) : [],
      lastSuccessfulChunk: json['lastSuccessfulChunk'] ?? 0,
      totalUploaded: json['totalUploaded'] ?? 0,
    );
  }
}

class Template {
  final String templateId;
  final String name;
  final Map<String, dynamic> fields;

  Template({
    required this.templateId,
    required this.name,
    required this.fields,
  });

  factory Template.fromJson(Map<String, dynamic> json) {
    return Template(
      templateId: json['template_id'] ?? json['id'] ?? '',
      name: json['name'] ?? '',
      fields: json['fields'] ?? {},
    );
  }
}
