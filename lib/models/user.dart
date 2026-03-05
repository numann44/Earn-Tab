class UserProfile {
  final String uid;
  final String email;
  final String nickname;
  final String? photoUrl;
  final String? state;
  final String? city;
  final String? company;
  final List<Job> jobs;
  final bool isPremium;
  final DateTime? premiumActivatedAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  UserProfile({
    required this.uid,
    required this.email,
    required this.nickname,
    this.photoUrl,
    this.state,
    this.city,
    this.company,
    this.jobs = const [],
    this.isPremium = false,
    this.premiumActivatedAt,
    required this.createdAt,
    required this.updatedAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'uid': uid,
      'email': email,
      'nickname': nickname,
      'photoUrl': photoUrl,
      'state': state,
      'city': city,
      'company': company,
      'jobs': jobs.map((job) => job.toJson()).toList(),
      'isPremium': isPremium,
      'premiumActivatedAt': premiumActivatedAt?.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      uid: json['uid'],
      email: json['email'],
      nickname: json['nickname'],
      photoUrl: json['photoUrl'],
      state: json['state'],
      city: json['city'],
      company: json['company'],
      jobs: (json['jobs'] as List?)
          ?.map((jobJson) => Job.fromJson(jobJson))
          .toList() ?? [],
      isPremium: json['isPremium'] ?? false,
      premiumActivatedAt: json['premiumActivatedAt'] != null 
          ? DateTime.parse(json['premiumActivatedAt']) 
          : null,
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: DateTime.parse(json['updatedAt']),
    );
  }

  UserProfile copyWith({
    String? uid,
    String? email,
    String? nickname,
    String? photoUrl,
    String? state,
    String? city,
    String? company,
    List<Job>? jobs,
    bool? isPremium,
    DateTime? premiumActivatedAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      uid: uid ?? this.uid,
      email: email ?? this.email,
      nickname: nickname ?? this.nickname,
      photoUrl: photoUrl ?? this.photoUrl,
      state: state ?? this.state,
      city: city ?? this.city,
      company: company ?? this.company,
      jobs: jobs ?? this.jobs,
      isPremium: isPremium ?? this.isPremium,
      premiumActivatedAt: premiumActivatedAt ?? this.premiumActivatedAt,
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
