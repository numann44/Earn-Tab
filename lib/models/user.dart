class UserProfile {
  final String uid;
  final String email;
  final String nickname;
  final String? displayName;
  final String? photoUrl;
  final String? state;
  final String? city;
  final String? company;
  final List<Job> jobs;
  final bool isPremium;
  final DateTime? premiumActivatedAt;
  final bool onboardingCompleted;
  final int onboardingVersion;
  final DateTime? onboardingCompletedAt;
  final String? mainJobType;
  final double? hourlyWage;
  final int? weeklyHours;
  final String? housingType;
  final double? savingsGoal;
  final List<String> authProviders;
  final DateTime createdAt;
  final DateTime updatedAt;

  UserProfile({
    required this.uid,
    required this.email,
    required this.nickname,
    this.displayName,
    this.photoUrl,
    this.state,
    this.city,
    this.company,
    this.jobs = const [],
    this.isPremium = false,
    this.premiumActivatedAt,
    this.onboardingCompleted = false,
    this.onboardingVersion = 0,
    this.onboardingCompletedAt,
    this.mainJobType,
    this.hourlyWage,
    this.weeklyHours,
    this.housingType,
    this.savingsGoal,
    this.authProviders = const [],
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'email': email,
      'nickname': nickname,
      'displayName': displayName,
      'photoUrl': photoUrl,
      'state': state,
      'city': city,
      'company': company,
      'jobs': jobs.map((job) => job.toJson()).toList(),
      'isPremium': isPremium,
      'premiumActivatedAt': premiumActivatedAt?.toIso8601String(),
      'onboardingCompleted': onboardingCompleted,
      'onboardingVersion': onboardingVersion,
      'onboardingCompletedAt': onboardingCompletedAt?.toIso8601String(),
      'mainJobType': mainJobType,
      'hourlyWage': hourlyWage,
      'weeklyHours': weeklyHours,
      'housingType': housingType,
      'savingsGoal': savingsGoal,
      'authProviders': authProviders,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    DateTime parseDate(dynamic value, DateTime fallback) {
      if (value is DateTime) return value;
      if (value is String && value.isNotEmpty) {
        return DateTime.tryParse(value) ?? fallback;
      }
      return fallback;
    }

    double? parseDouble(dynamic value) {
      if (value == null) return null;
      if (value is num) return value.toDouble();
      return double.tryParse(value.toString());
    }

    int? parseInt(dynamic value) {
      if (value == null) return null;
      if (value is int) return value;
      if (value is num) return value.toInt();
      return int.tryParse(value.toString());
    }

    final now = DateTime.now();
    final createdAt = parseDate(json['createdAt'], now);
    final updatedAt = parseDate(json['updatedAt'], createdAt);

    return UserProfile(
      uid: json['uid'] as String? ?? '',
      email: json['email'] as String? ?? '',
      nickname: json['nickname'] as String? ?? '',
      displayName: json['displayName'] as String?,
      photoUrl: json['photoUrl'],
      state: json['state'],
      city: json['city'],
      company: json['company'],
      jobs:
          (json['jobs'] as List?)
              ?.map((jobJson) => Job.fromJson(jobJson))
              .toList() ??
          [],
      isPremium: json['isPremium'] ?? false,
      premiumActivatedAt: json['premiumActivatedAt'] != null
          ? parseDate(json['premiumActivatedAt'], now)
          : null,
      onboardingCompleted: json['onboardingCompleted'] == true,
      onboardingVersion: parseInt(json['onboardingVersion']) ?? 0,
      onboardingCompletedAt: json['onboardingCompletedAt'] != null
          ? parseDate(json['onboardingCompletedAt'], now)
          : null,
      mainJobType: json['mainJobType'] as String?,
      hourlyWage: parseDouble(json['hourlyWage']),
      weeklyHours: parseInt(json['weeklyHours']),
      housingType: json['housingType'] as String?,
      savingsGoal: parseDouble(json['savingsGoal']),
      authProviders:
          (json['authProviders'] as List?)
              ?.map((provider) => provider.toString())
              .toList() ??
          const [],
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  UserProfile copyWith({
    String? uid,
    String? email,
    String? nickname,
    String? displayName,
    String? photoUrl,
    String? state,
    String? city,
    String? company,
    List<Job>? jobs,
    bool? isPremium,
    DateTime? premiumActivatedAt,
    bool? onboardingCompleted,
    int? onboardingVersion,
    DateTime? onboardingCompletedAt,
    String? mainJobType,
    double? hourlyWage,
    int? weeklyHours,
    String? housingType,
    double? savingsGoal,
    List<String>? authProviders,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      nickname: nickname ?? this.nickname,
      displayName: displayName ?? this.displayName,
      photoUrl: photoUrl ?? this.photoUrl,
      state: state ?? this.state,
      city: city ?? this.city,
      company: company ?? this.company,
      jobs: jobs ?? this.jobs,
      isPremium: isPremium ?? this.isPremium,
      premiumActivatedAt: premiumActivatedAt ?? this.premiumActivatedAt,
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      onboardingVersion: onboardingVersion ?? this.onboardingVersion,
      onboardingCompletedAt:
          onboardingCompletedAt ?? this.onboardingCompletedAt,
      mainJobType: mainJobType ?? this.mainJobType,
      hourlyWage: hourlyWage ?? this.hourlyWage,
      weeklyHours: weeklyHours ?? this.weeklyHours,
      housingType: housingType ?? this.housingType,
      savingsGoal: savingsGoal ?? this.savingsGoal,
      authProviders: authProviders ?? this.authProviders,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? DateTime.now(),
    );
  }
}

class Job {
  final String id;
  final String companyName;
  final String position;
  final String? description;
  final double? hourlyRate;
  final bool isActive;
  final int order;

  Job({
    required this.id,
    required this.companyName,
    required this.position,
    this.description,
    this.hourlyRate,
    this.isActive = true,
    required this.order,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'companyName': companyName,
      'position': position,
      'description': description,
      'hourlyRate': hourlyRate,
      'isActive': isActive,
      'order': order,
    };
  }

  factory Job.fromJson(Map<String, dynamic> json) {
    return Job(
      id: json['id'],
      companyName: json['companyName'],
      position: json['position'],
      description: json['description'],
      hourlyRate: json['hourlyRate']?.toDouble(),
      isActive: json['isActive'] ?? true,
      order: json['order'] ?? 0,
    );
  }

  Job copyWith({
    String? id,
    String? companyName,
    String? position,
    String? description,
    double? hourlyRate,
    bool? isActive,
    int? order,
  }) {
    return Job(
      id: id ?? this.id,
      companyName: companyName ?? this.companyName,
      position: position ?? this.position,
      description: description ?? this.description,
      hourlyRate: hourlyRate ?? this.hourlyRate,
      isActive: isActive ?? this.isActive,
      order: order ?? this.order,
    );
  }
}
