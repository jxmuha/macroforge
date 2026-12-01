/// The signed-up user and their daily targets.
class UserProfile {
  const UserProfile({
    required this.name,
    required this.email,
    required this.calorieTarget,
    required this.proteinTarget,
    required this.carbsTarget,
    required this.fatTarget,
    this.streak = 5, // mock value for the dashboard pill
  });

  final String name;
  final String email;
  final int calorieTarget;
  final int proteinTarget;
  final int carbsTarget;
  final int fatTarget;
  final int streak;

  String get firstName {
    final parts = name.trim().split(RegExp(r'\s+'));
    return parts.isEmpty || parts.first.isEmpty ? 'Athlete' : parts.first;
  }
}
