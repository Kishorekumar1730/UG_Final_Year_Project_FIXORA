class AuthSessionModel {
  final String token;
  final String userId;
  final String role; // 'technician' | 'customer'
  final String displayName;
  final String email;
  final String mobileNumber;
  final DateTime expiresAt;
  final DateTime createdAt;
  final bool rememberMe;
  final Map<String, dynamic>? userData;

  AuthSessionModel({
    required this.token,
    required this.userId,
    required this.role,
    required this.displayName,
    required this.email,
    required this.mobileNumber,
    required this.expiresAt,
    required this.createdAt,
    this.rememberMe = true,
    this.userData,
  });

  bool get isExpired => DateTime.now().isAfter(expiresAt);

  Map<String, dynamic> toJson() => {
        'token': token,
        'userId': userId,
        'role': role,
        'displayName': displayName,
        'email': email,
        'mobileNumber': mobileNumber,
        'expiresAt': expiresAt.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
        'rememberMe': rememberMe,
        'userData': userData,
      };

  factory AuthSessionModel.fromJson(Map<String, dynamic> json) =>
      AuthSessionModel(
        token: json['token'] ?? '',
        userId: json['userId'] ?? '',
        role: json['role'] ?? 'technician',
        displayName: json['displayName'] ?? '',
        email: json['email'] ?? '',
        mobileNumber: json['mobileNumber'] ?? '',
        expiresAt: json['expiresAt'] != null
            ? DateTime.parse(json['expiresAt'])
            : DateTime.now().add(const Duration(days: 30)),
        createdAt: json['createdAt'] != null
            ? DateTime.parse(json['createdAt'])
            : DateTime.now(),
        rememberMe: json['rememberMe'] ?? true,
        userData: json['userData'] != null
            ? Map<String, dynamic>.from(json['userData'])
            : null,
      );
}
