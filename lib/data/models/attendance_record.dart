class AttendanceRecord {
  const AttendanceRecord({
    required this.id,
    required this.courseCode,
    required this.courseName,
    required this.room,
    required this.checkedInAt,
    required this.status,
    required this.qrCode,
  });

  final String id;
  final String courseCode;
  final String courseName;
  final String room;
  final DateTime checkedInAt;
  final String status;
  final String qrCode;

  factory AttendanceRecord.fromJson(Map<String, dynamic> json) {
    return AttendanceRecord(
      id: (json['id'] ?? '').toString(),
      courseCode: (json['courseCode'] ?? '').toString(),
      courseName: (json['courseName'] ?? '').toString(),
      room: (json['room'] ?? '').toString(),
      checkedInAt:
          DateTime.tryParse((json['checkedInAt'] ?? '').toString()) ??
              DateTime.now(),
      status: (json['status'] ?? 'Có mặt').toString(),
      qrCode: (json['qrCode'] ?? '').toString(),
    );
  }
}

class SampleQrCode {
  const SampleQrCode({
    required this.label,
    required this.qrCode,
    required this.isValid,
  });

  final String label;
  final String qrCode;
  final bool isValid;

  factory SampleQrCode.fromJson(Map<String, dynamic> json) {
    return SampleQrCode(
      label: (json['label'] ?? '').toString(),
      qrCode: (json['qrCode'] ?? '').toString(),
      isValid: json['isValid'] as bool? ?? true,
    );
  }
}

class AttendanceOverview {
  const AttendanceOverview({
    required this.records,
    required this.sampleQrCodes,
  });

  final List<AttendanceRecord> records;
  final List<SampleQrCode> sampleQrCodes;
}

class AttendanceCheckInResult {
  const AttendanceCheckInResult({
    required this.success,
    required this.message,
    this.record,
  });

  final bool success;
  final String message;
  final AttendanceRecord? record;
}
