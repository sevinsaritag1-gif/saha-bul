class Kullanici {
  final String uid;
  final String email;
  final String isim;

  Kullanici({
    required this.uid,
    required this.email,
    required this.isim,
  });

  factory Kullanici.fromMap(Map<String, dynamic> map, String uid) {
    return Kullanici(
      uid: uid,
      email: map['email'] ?? '',
      isim: map['isim'] ?? '',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'isim': isim,
    };
  }
}