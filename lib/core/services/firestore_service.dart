import 'package:cloud_firestore/cloud_firestore.dart';

/// The Firestore calls the app makes. It knows nothing about bookings.
class FirestoreService {
  FirestoreService(this._firestore);

  final FirebaseFirestore _firestore;

  /// The documents matching every value in [equalTo], updating live.
  ///
  /// Only what the server has confirmed is emitted: an offline cache could make
  /// a taken slot look free.
  Stream<List<Map<String, dynamic>>> watch(
    String collection, {
    required Map<String, Object> equalTo,
  }) {
    var query =
        _firestore.collection(collection) as Query<Map<String, dynamic>>;
    for (final MapEntry(:key, :value) in equalTo.entries) {
      query = query.where(key, isEqualTo: value);
    }
    return query
        .snapshots(includeMetadataChanges: true)
        .where((snapshot) => !snapshot.metadata.isFromCache)
        .map((snapshot) => [for (final doc in snapshot.docs) doc.data()]);
  }

  /// The server's copy of the document at [path], or null when there is none.
  Future<Map<String, dynamic>?> read(String path) async {
    final snapshot = await _firestore
        .doc(path)
        .get(const GetOptions(source: Source.server));
    return snapshot.data();
  }

  /// In one transaction, writes every document in [documents] (path to data),
  /// unless there is already a document at [guardPath].
  ///
  /// Returns null once written, or the data already at [guardPath].
  Future<Map<String, dynamic>?> setAllUnlessExists({
    required String guardPath,
    required Map<String, Map<String, dynamic>> documents,
  }) {
    return _firestore.runTransaction((transaction) async {
      final guard = await transaction.get(_firestore.doc(guardPath));
      if (guard.exists) return guard.data();
      for (final MapEntry(key: path, value: data) in documents.entries) {
        transaction.set(_firestore.doc(path), data);
      }
      return null;
      // How the booking timeouts fit together: Firestore gives up on the
      // transaction after these 15 s. FirestoreBookingRepo stops waiting for
      // it a little earlier (commitTimeout, 14 s), so that its overall limit
      // (bookingTimeout, 20 s) still leaves time to read whether the booking
      // was saved.
    }, timeout: const Duration(seconds: 15));
  }
}
