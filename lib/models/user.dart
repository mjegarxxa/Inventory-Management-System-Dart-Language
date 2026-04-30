class User {
  final int? userId;
  final String username;
  final String? passwordHash;
  final String? email;
  final bool biometricsEnabled;
  final String? deviceId;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? lastLogin;
  
  // Additional fields for registration (not in Users table, but needed)
  final String firstName;
  final String lastName;
  final String storeCode;
  final String? password; // Only for registration
  final String? token; // JWT token from login

  User({
    this.userId,
    required this.username,
    this.passwordHash,
    this.email,
    this.biometricsEnabled = false,
    this.deviceId,
    this.isActive = true,
    this.createdAt,
    this.lastLogin,
    required this.firstName,
    required this.lastName,
    required this.storeCode,
    this.password,
    this.token,
  });

  Map<String, dynamic> toJson() {
    final Map<String, dynamic> data = {
      'username': username,
      'firstName': firstName,
      'lastName': lastName,
      'storeCode': storeCode,
    };
    if (password != null) data['password'] = password;
    if (email != null) data['email'] = email;
    return data;
  }

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      userId: json['userId'] ?? json['userID'],
      username: json['username'],
      passwordHash: json['passwordHash'],
      email: json['email'],
      biometricsEnabled: json['biometricsEnabled'] ?? false,
      deviceId: json['deviceId'] ?? json['deviceID'],
      isActive: json['isActive'] ?? true,
      createdAt: json['createdAt'] != null ? DateTime.parse(json['createdAt']) : null,
      lastLogin: json['lastLogin'] != null ? DateTime.parse(json['lastLogin']) : null,
      firstName: json['firstName'] ?? '',
      lastName: json['lastName'] ?? '',
      storeCode: json['storeCode'] ?? '',
      token: json['token'],
    );
  }
}

// Login Request Model
class LoginRequest {
  final String username;
  final String password;

  LoginRequest({required this.username, required this.password});

  Map<String, dynamic> toJson() => {
    'username': username,
    'password': password,
  };
}

// Register Request Model
class RegisterRequest {
  final String firstName;
  final String lastName;
  final String username;
  final String password;
  final String storeCode;
  final String? email;

  RegisterRequest({
    required this.firstName,
    required this.lastName,
    required this.username,
    required this.password,
    required this.storeCode,
    this.email,
  });

  Map<String, dynamic> toJson() => {
    'firstName': firstName,
    'lastName': lastName,
    'username': username,
    'password': password,
    'storeCode': storeCode,
    if (email != null) 'email': email,
  };
}