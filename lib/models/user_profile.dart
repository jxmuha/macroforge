/// The signed-up user and their daily targets.
class UserProfile {
  const UserProfile({
    required this.name,
    required this.email,
    required this.calorieTarget,
    required this.proteinTarget,
    required this.carbsTarget,
    required this.fatTarget,
    this.goal = 'maintain',
    this.heightCm = 175.0,
    this.weightKg = 75.0,
    this.authToken,
  });

  final String name;
  final String email;
  final int calorieTarget;
  final int proteinTarget;
  final int carbsTarget;
  final int fatTarget;
  final String goal;
  final double heightCm;
  final double weightKg;
  final String? authToken;

  UserProfile copyWith({
    String? name,
    String? email,
    int? calorieTarget,
    int? proteinTarget,
    int? carbsTarget,
    int? fatTarget,
    String? goal,
    double? heightCm,
    double? weightKg,
    String? authToken,
  }) {
    return UserProfile(
      name: name ?? this.name,
      email: email ?? this.email,
      calorieTarget: calorieTarget ?? this.calorieTarget,
      proteinTarget: proteinTarget ?? this.proteinTarget,
      carbsTarget: carbsTarget ?? this.carbsTarget,
      fatTarget: fatTarget ?? this.fatTarget,
      goal: goal ?? this.goal,
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      authToken: authToken ?? this.authToken,
    );
  }

  String get firstName {
    final parts = name.trim().split(RegExp(r'\s+'));
    return parts.isEmpty || parts.first.isEmpty ? 'Athlete' : parts.first;
  }
}
