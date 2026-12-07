import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SamarRideService {
  SamarRideService({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  User get _user {
    final user = _auth.currentUser;
    if (user == null) {
      throw StateError('يجب تسجيل الدخول أولاً.');
    }
    return user;
  }

  Future<void> ensurePassengerProfile({String? displayName}) async {
    final user = _user;
    final profile = _firestore.collection('users').doc(user.uid);
    final snapshot = await profile.get();

    if (!snapshot.exists) {
      await profile.set({
        'uid': user.uid,
        'email': user.email ?? '',
        'displayName': displayName?.trim().isNotEmpty == true
            ? displayName!.trim()
            : (user.displayName ?? ''),
        'createdAt': FieldValue.serverTimestamp(),
        'lastSeenAt': FieldValue.serverTimestamp(),
      });
    } else {
      await profile.update({'lastSeenAt': FieldValue.serverTimestamp()});
    }
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> watchDriverProfile() {
    return _firestore.collection('drivers').doc(_user.uid).snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchPassengerRides() {
    return _firestore
        .collection('ride_requests')
        .where('passengerId', isEqualTo: _user.uid)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchOpenRides() {
    return _firestore
        .collection('ride_requests')
        .where('status', isEqualTo: 'searching')
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchDriverRides() {
    return _firestore
        .collection('ride_requests')
        .where('assignedDriverId', isEqualTo: _user.uid)
        .snapshots();
  }

  Future<void> createRide({
    required String pickupAddress,
    required String destinationAddress,
  }) async {
    final pickup = pickupAddress.trim();
    final destination = destinationAddress.trim();
    if (pickup.isEmpty || destination.isEmpty) {
      throw ArgumentError('أدخل موقع الانطلاق والوجهة.');
    }

    await _firestore.collection('ride_requests').add({
      'passengerId': _user.uid,
      'status': 'searching',
      'pickup': {'address': pickup},
      'destination': {'address': destination},
      'requestedCategory': 'standard',
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> cancelRide(String rideId) async {
    await _firestore.collection('ride_requests').doc(rideId).update({
      'status': 'cancelled',
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> acceptRide(String rideId) async {
    final driverId = _user.uid;
    final ride = _firestore.collection('ride_requests').doc(rideId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(ride);
      if (!snapshot.exists || snapshot.data()?['status'] != 'searching') {
        throw StateError('تم قبول الطلب من سائق آخر أو لم يعد متاحاً.');
      }

      transaction.update(ride, {
        'status': 'accepted',
        'assignedDriverId': driverId,
        'acceptedAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> advanceRide(String rideId, String currentStatus) async {
    final nextStatus = switch (currentStatus) {
      'accepted' => 'in_progress',
      'in_progress' => 'completed',
      _ => throw StateError('لا يمكن تحديث حالة هذه الرحلة.'),
    };

    await _firestore.collection('ride_requests').doc(rideId).update({
      'status': nextStatus,
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }
}
