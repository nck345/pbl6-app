class AppUser {
  final String username;
  final String role;
  final String displayName;

  const AppUser({
    required this.username,
    required this.role,
    required this.displayName,
  });

  bool get isAdmin => role == 'admin';

  factory AppUser.fromJson(Map<String, dynamic> j) => AppUser(
        username: (j['username'] ?? '').toString(),
        role: (j['role'] ?? 'user').toString(),
        displayName: (j['display_name'] ?? j['username'] ?? '').toString(),
      );

  Map<String, dynamic> toJson() => {
        'username': username,
        'role': role,
        'display_name': displayName,
      };
}
