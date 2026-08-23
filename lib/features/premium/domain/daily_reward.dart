/// One tile on the seven-day board.
class DailyRewardDay {
  const DailyRewardDay({
    required this.day,
    required this.freeAmount,
    required this.premiumAmount,
    required this.claimed,
    required this.claimable,
  });

  /// 1 through 7.
  final int day;

  final int freeAmount;
  final int premiumAmount;

  /// Already taken, in the run standing now.
  final bool claimed;

  /// Today's, and not yet taken. At most one tile is ever true.
  final bool claimable;

  factory DailyRewardDay.fromJson(Map<String, dynamic> json) => DailyRewardDay(
    day: json['day'] as int? ?? 1,
    freeAmount: json['freeAmount'] as int? ?? 0,
    premiumAmount: json['premiumAmount'] as int? ?? 0,
    claimed: json['claimed'] as bool? ?? false,
    claimable: json['claimable'] as bool? ?? false,
  );
}

/// Where the run stands.
class DailyRewards {
  const DailyRewards({
    required this.balance,
    required this.streak,
    required this.claimedToday,
    required this.isPremium,
    required this.days,
    required this.resetsAt,
  });

  /// GiftCoins held. Counted by the server; nothing here adds to it.
  final int balance;

  /// Which day of the run today is, 1 to 7.
  final int streak;

  final bool claimedToday;
  final bool isPremium;
  final List<DailyRewardDay> days;

  /// When the next day begins, as an instant — the day turns in Turkey and
  /// the reader may not be there.
  final DateTime resetsAt;

  /// Whether there is anything to take right now.
  bool get hasClaim => !claimedToday && days.any((d) => d.claimable);

  factory DailyRewards.fromJson(Map<String, dynamic> json) => DailyRewards(
    balance: json['balance'] as int? ?? 0,
    streak: json['streak'] as int? ?? 1,
    claimedToday: json['claimedToday'] as bool? ?? false,
    isPremium: json['isPremium'] as bool? ?? false,
    days: (json['days'] as List<dynamic>? ?? const [])
        .map((e) => DailyRewardDay.fromJson(e as Map<String, dynamic>))
        .toList(),
    resetsAt: DateTime.parse(json['resetsAt'] as String).toLocal(),
  );
}

/// What a claim paid.
class DailyRewardClaim {
  const DailyRewardClaim({
    required this.streak,
    required this.freeAmount,
    required this.premiumAmount,
    required this.balance,
  });

  final int streak;
  final int freeAmount;

  /// Zero unless the claimer is subscribed. Decided by the server.
  final int premiumAmount;

  final int balance;

  int get total => freeAmount + premiumAmount;

  factory DailyRewardClaim.fromJson(Map<String, dynamic> json) =>
      DailyRewardClaim(
        streak: json['streak'] as int? ?? 1,
        freeAmount: json['freeAmount'] as int? ?? 0,
        premiumAmount: json['premiumAmount'] as int? ?? 0,
        balance: json['balance'] as int? ?? 0,
      );
}
