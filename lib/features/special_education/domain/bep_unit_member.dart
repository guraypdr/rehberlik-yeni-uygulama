/// BEP geliştirme birimi üyesinin rolü.
enum BepUnitMemberType {
  president,
  counselor,
  homeroom,
  teacher,
  parent;

  String get storageKey => switch (this) {
    BepUnitMemberType.president => 'president',
    BepUnitMemberType.counselor => 'counselor',
    BepUnitMemberType.homeroom => 'homeroom',
    BepUnitMemberType.teacher => 'teacher',
    BepUnitMemberType.parent => 'parent',
  };

  /// İmza tablosunda ve tutanakta kullanılan açık ünvan.
  String get roleLabel => switch (this) {
    BepUnitMemberType.president => 'BEP Geliştirme Birimi Başkanı',
    BepUnitMemberType.counselor => 'Psikolojik Danışman',
    BepUnitMemberType.homeroom => 'Sınıf Rehber Öğretmeni',
    BepUnitMemberType.teacher => 'Ders Öğretmeni',
    BepUnitMemberType.parent => 'Öğrenci Velisi',
  };

  static BepUnitMemberType fromStorage(String value) =>
      BepUnitMemberType.values.firstWhere(
        (type) => type.storageKey == value,
        orElse: () => BepUnitMemberType.teacher,
      );
}

/// Öğrenciye özel BEP geliştirme birimi üyesi.
class BepUnitMember {
  const BepUnitMember({
    required this.studentId,
    required this.key,
    required this.type,
    this.refId,
    required this.name,
    required this.roleLabel,
    this.sortOrder = 0,
  });

  final int studentId;

  /// `staff_<id>`, `teacher_<id>`, `parent_mother` gibi kararlı anahtar.
  final String key;
  final BepUnitMemberType type;

  /// `school_staff.id` veya `teachers.id`; velilerde null.
  final int? refId;

  /// Tutanak ve imza tablosunda görünen ad Soyad.
  final String name;

  final String roleLabel;
  final int sortOrder;

  factory BepUnitMember.fromMap(Map<String, Object?> map) => BepUnitMember(
    studentId: map['student_id'] as int,
    key: map['member_key'] as String,
    type: BepUnitMemberType.fromStorage(map['member_type'] as String),
    refId: map['ref_id'] as int?,
    name: map['name'] as String,
    roleLabel: map['role_label'] as String,
    sortOrder: (map['sort_order'] as int?) ?? 0,
  );

  Map<String, Object?> toMap() => {
    'student_id': studentId,
    'member_key': key,
    'member_type': type.storageKey,
    'ref_id': refId,
    'name': name,
    'role_label': roleLabel,
    'sort_order': sortOrder,
  };
}

/// İmza tablosundaki sıralama: birim başkanı, birim üyeleri, veli, sınıf
/// rehber öğretmeni, psikolojik danışman, ders öğretmenleri.
const bepUnitSignatureOrder = <BepUnitMemberType>[
  BepUnitMemberType.president,
  BepUnitMemberType.parent,
  BepUnitMemberType.homeroom,
  BepUnitMemberType.counselor,
  BepUnitMemberType.teacher,
];
