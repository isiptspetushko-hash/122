class BandMember {
  const BandMember({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.role,
    required this.yearsInBand,
    required this.fee,
    this.deletedAt,
  });

  final int id;
  final String firstName;
  final String lastName;
  final String role;
  final int yearsInBand;
  final int fee;
  final DateTime? deletedAt;

  String get fullName => '$lastName $firstName';
  bool get isDeleted => deletedAt != null;

  BandMember copyWith({
    String? firstName,
    String? lastName,
    String? role,
    int? yearsInBand,
    int? fee,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
  }) => BandMember(
    id: id,
    firstName: firstName ?? this.firstName,
    lastName: lastName ?? this.lastName,
    role: role ?? this.role,
    yearsInBand: yearsInBand ?? this.yearsInBand,
    fee: fee ?? this.fee,
    deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
  );
}
