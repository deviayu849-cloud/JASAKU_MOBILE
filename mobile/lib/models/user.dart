class User {
  final int id;
  final String name;
  final String email;
  final String role;
  final String phone;
  final String address;
  final String city;
  final String postalCode;
  final String specialization;
  final String status;
  final String description;       // <-- Tambahan baru
  final int yearsExperience;
  final String photoUrl;// <-- Tambahan baru

  User({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.phone = '',
    this.address = '',
    this.city = '',
    this.postalCode = '',
    this.specialization = '',
    this.status = '',
    this.description = '',        // <-- Tambahan baru
    this.yearsExperience = 0,     // <-- Tambahan baru
    this.photoUrl = '',
  });

  factory User.fromJson(Map<String, dynamic> json) {
    // Menangkap data dari relasi 'technician' jika dikirim oleh backend Laravel
    final technician = json['technician'] is Map<String, dynamic>
        ? json['technician'] as Map<String, dynamic>
        : null;

    final phone = (technician != null &&
            technician['phone'] != null &&
            technician['phone'].toString().isNotEmpty)
        ? technician['phone'].toString()
        : (json['phone']?.toString() ?? '');

    final address = (technician != null &&
            technician['address'] != null &&
            technician['address'].toString().isNotEmpty)
        ? technician['address'].toString()
        : (json['address']?.toString() ?? '');

    final city = (technician != null &&
            technician['city'] != null &&
            technician['city'].toString().isNotEmpty)
        ? technician['city'].toString()
        : (json['city']?.toString() ?? '');

    final postalCode = (technician != null &&
            technician['postal_code'] != null &&
            technician['postal_code'].toString().isNotEmpty)
        ? technician['postal_code'].toString()
        : (json['postal_code']?.toString() ?? '');

    final specialization = (technician != null &&
            technician['specialization'] != null &&
            technician['specialization'].toString().isNotEmpty)
        ? technician['specialization'].toString()
        : (json['specialization']?.toString() ?? '');

    final status = (technician != null &&
            technician['status'] != null &&
            technician['status'].toString().isNotEmpty)
        ? technician['status'].toString()
        : (json['status']?.toString() ?? '');

    final description = (technician != null &&
            technician['description'] != null &&
            technician['description'].toString().isNotEmpty)
        ? technician['description'].toString()
        : (json['description']?.toString() ?? '');

    final yearsExp = technician != null && technician['years_experience'] != null
        ? int.tryParse(technician['years_experience'].toString()) ?? 0
        : (int.tryParse((json['years_experience'] ?? 0).toString()) ?? 0);

    return User(
      id: json['id'] as int,
      name: json['name']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      role: json['role']?.toString() ?? 'customer',
      phone: phone,
      address: address,
      city: city,
      postalCode: postalCode,
      specialization: specialization,
      status: status,
      description: description,
      yearsExperience: yearsExp,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'role': role,
      'phone': phone,
      'address': address,
      'city': city,
      'postal_code': postalCode,
      'specialization': specialization,
      'status': status,
      'description': description,
      'years_experience': yearsExperience,
    };
  }

  bool get isCustomer => role == 'customer';
  bool get isTechnician => role == 'technician';
  bool get isAdmin => role == 'admin';
}
