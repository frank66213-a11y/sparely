/// The signed-in user's store (retailers/{uid} in Firestore).
/// Its existence is what authorizes running a register.
class RetailerProfile {
  const RetailerProfile({required this.name, required this.bonusCents});

  final String name;
  final int bonusCents;

  factory RetailerProfile.fromMap(Map<String, dynamic> data) {
    return RetailerProfile(
      name: (data['name'] ?? 'My store') as String,
      bonusCents: (data['bonusCents'] ?? 0) as int,
    );
  }
}
