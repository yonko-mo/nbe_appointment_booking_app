class Branch {
  const Branch({required this.id, required this.name});

  /// Stable identifier, stored with each booking and used in Firestore document
  /// IDs. Never change it once bookings exist.
  final String id;

  /// Arabic name shown in the dropdown.
  final String name;
}
