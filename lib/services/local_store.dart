import 'dart:async';
import '../models.dart';
import 'app_service.dart';

class User {
  final String uid;
  final String? email;
  const User(this.uid, this.email);
}

class FirebaseAuth {
  FirebaseAuth._();
  static final instance = FirebaseAuth._();
  User? get currentUser {
    final u = AppService.instance.currentUser;
    return u == null ? null : User(u.uid, u.email);
  }
}

class SetOptions {
  final bool merge;
  const SetOptions({this.merge = false});
}

class DocumentSnapshot<T> {
  final String id;
  final T? _value;
  const DocumentSnapshot(this.id, this._value);
  T? data() => _value;
}

class QuerySnapshot<T> {
  final List<DocumentSnapshot<T>> docs;
  const QuerySnapshot(this.docs);
}

class FirebaseFirestore {
  FirebaseFirestore._();
  static final instance = FirebaseFirestore._();
  CollectionReference<Map<String, dynamic>> collection(String name) =>
      CollectionReference(name);
}

class CollectionReference<T> extends Query<T> {
  CollectionReference(super.name);
  DocumentReference<T> doc([String? id]) => DocumentReference(name, id ?? '');
  Future<DocumentReference<T>> add(Map<String, dynamic> data) async {
    if (name != 'appointments') {
      throw UnsupportedError('Only appointments can be created here.');
    }
    final d = DoctorModel(
        id: '${data['doctorId']}',
        name: data['doctorName'] ?? 'Doctor',
        specialization: data['specialization'] ?? 'General Physician',
        experience: 1,
        rating: 5,
        fee: (data['fee'] as num?)?.toInt() ?? 300);
    await AppService.instance.createAppointment(
        doctor: d,
        dateTime: DateTime.tryParse('${data['dateTime']}') ?? DateTime.now(),
        reason: data['reason'] ?? 'General consultation',
        paymentSubmitted: data['paymentSubmitted'] == true);
    return DocumentReference(name, '');
  }
}

class DocumentReference<T> {
  final String collectionName, id;
  DocumentReference(this.collectionName, this.id);
  Future<DocumentSnapshot<Map<String, dynamic>>> get() async {
    if (collectionName == 'users') {
      final u = await AppService.instance.getUserProfile(id);
      return DocumentSnapshot(id, u);
    }
    if (collectionName == 'doctors') {
      final u = await AppService.instance.getUserProfile(id);
      return DocumentSnapshot(id, u);
    }
    throw UnsupportedError(collectionName);
  }

  Future<void> update(Map<String, dynamic> data) async {
    if (collectionName == 'appointments') {
      return AppService.instance.updateAppointment(id, data);
    }
    return AppService.instance.updateUserProfile(id, data);
  }

  Future<void> set(Map<String, dynamic> data, [SetOptions? options]) async =>
      AppService.instance.updateUserProfile(id, data);
}

class Query<T> {
  final String name;
  final List<_Filter> _filters = [];
  String? _order;
  bool _descending = false;
  int? _max;
  Query(this.name);
  Query<T> where(String field, {Object? isEqualTo}) {
    _filters.add(_Filter(field, isEqualTo));
    return this;
  }

  Query<T> orderBy(String field, {bool descending = false}) {
    _order = field;
    _descending = descending;
    return this;
  }

  Query<T> limit(int value) {
    _max = value;
    return this;
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> snapshots() async* {
    final docs = await _load();
    yield QuerySnapshot(docs
        .map((e) => DocumentSnapshot<Map<String, dynamic>>('${e['id']}', e))
        .toList());
  }

  Future<List<Map<String, dynamic>>> _load() async {
    List<Map<String, dynamic>> items;
    if (name == 'appointments') {
      items = (await AppService.instance.getAppointments())
          .map((a) => {
                'id': a.id,
                'patientId': a.patientId,
                'doctorId': a.doctorId,
                'doctorName': a.doctorName,
                'specialization': a.specialization,
                'dateTime': a.dateTime,
                'reason': a.reason,
                'fee': a.fee,
                'status': a.status,
                'patientName': a.patientName,
                'patientEmail': a.patientEmail,
                'notes': a.notes,
                'prescription': a.prescription,
                'paymentStatus': a.paymentStatus,
                'paymentSubmittedAt': a.paymentSubmittedAt
              })
          .toList();
    } else if (name == 'doctors') {
      items = (await AppService.instance.getDoctors())
          .map((d) => {
                'id': d.id,
                'name': d.name,
                'email': d.email,
                'phone': d.phone,
                'specialization': d.specialization,
                'experience': d.experience,
                'rating': d.rating,
                'fee': d.fee
              })
          .toList();
    } else {
      items = [];
    }
    for (final f in _filters) {
      items = items.where((x) => x[f.field] == f.value).toList();
    }
    if (_order != null) {
      items.sort((a, b) {
        final aa = a[_order];
        final bb = b[_order];
        final c = aa is DateTime && bb is DateTime
            ? aa.compareTo(bb)
            : '$aa'.compareTo('$bb');
        return _descending ? -c : c;
      });
    }
    if (_max != null) items = items.take(_max!).toList();
    return items;
  }
}

class _Filter {
  final String field;
  final Object? value;
  const _Filter(this.field, this.value);
}
