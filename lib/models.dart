class DoctorModel {
  final String id, name, specialization;
  final int experience, fee;
  final double rating;
  final String? email, phone;
  const DoctorModel(
      {required this.id,
      required this.name,
      required this.specialization,
      required this.experience,
      required this.rating,
      required this.fee,
      this.email,
      this.phone});
  factory DoctorModel.fromJson(Map<String, dynamic> d) => DoctorModel(
      id: '${d['id']}',
      name: d['name'] ?? 'Doctor',
      specialization: d['specialization'] ?? 'General Physician',
      experience: (d['experience'] as num?)?.toInt() ?? 1,
      rating: (d['rating'] as num?)?.toDouble() ?? 5,
      fee: (d['fee'] as num?)?.toInt() ?? 300,
      email: d['email'],
      phone: d['phone']);
  factory DoctorModel.fromDoc(dynamic doc) => DoctorModel.fromJson(
      {...((doc.data() as Map<String, dynamic>?) ?? {}), 'id': doc.id});
}

class AppointmentModel {
  final String id,
      patientId,
      doctorId,
      doctorName,
      specialization,
      reason,
      status,
      patientName;
  final DateTime dateTime;
  final int fee;
  final String? patientEmail,
      notes,
      prescription,
      paymentStatus,
      paymentSubmittedAt;
  const AppointmentModel(
      {required this.id,
      required this.patientId,
      required this.doctorId,
      required this.doctorName,
      required this.specialization,
      required this.dateTime,
      required this.reason,
      required this.fee,
      required this.status,
      required this.patientName,
      this.patientEmail,
      this.notes,
      this.prescription,
      this.paymentStatus,
      this.paymentSubmittedAt});
  factory AppointmentModel.fromJson(Map<String, dynamic> d) => AppointmentModel(
      id: '${d['id']}',
      patientId: '${d['patientId']}',
      doctorId: '${d['doctorId']}',
      doctorName: d['doctorName'] ?? 'Doctor',
      specialization: d['specialization'] ?? 'General Physician',
      dateTime:
          DateTime.tryParse('${d['dateTime']}')?.toLocal() ?? DateTime.now(),
      reason: d['reason'] ?? '',
      fee: (d['fee'] as num?)?.toInt() ?? 0,
      status: d['status'] ?? 'upcoming',
      patientName: d['patientName'] ?? 'Patient',
      patientEmail: d['patientEmail'],
      notes: d['notes'],
      prescription: d['prescription'],
      paymentStatus: d['paymentStatus'] ?? 'not_submitted',
      paymentSubmittedAt: d['paymentSubmittedAt']);
  factory AppointmentModel.fromDoc(dynamic doc) {
    final d = {...((doc.data() as Map<String, dynamic>?) ?? {}), 'id': doc.id};
    final value = d['dateTime'];
    if (value is DateTime) d['dateTime'] = value.toIso8601String();
    return AppointmentModel.fromJson(d);
  }
  Map<String, dynamic> toMap() => {
        'patientId': patientId,
        'doctorId': doctorId,
        'doctorName': doctorName,
        'specialization': specialization,
        'dateTime': dateTime.toIso8601String(),
        'reason': reason,
        'fee': fee,
        'status': status,
        'patientName': patientName,
        'patientEmail': patientEmail,
        'notes': notes,
        'prescription': prescription,
        'paymentStatus': paymentStatus,
        'paymentSubmittedAt': paymentSubmittedAt
      };
}
