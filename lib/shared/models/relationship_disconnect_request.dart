class RelationshipDisconnectRequest {
  const RelationshipDisconnectRequest({
    required this.id,
    required this.relationshipId,
    required this.requesterProfileId,
    required this.partnerProfileId,
    required this.requestedAt,
    required this.confirmableAt,
    this.canceledAt,
    this.confirmedAt,
  });

  final String id;
  final String relationshipId;
  final String requesterProfileId;
  final String partnerProfileId;
  final DateTime requestedAt;
  final DateTime confirmableAt;
  final DateTime? canceledAt;
  final DateTime? confirmedAt;

  bool get isPending => canceledAt == null && confirmedAt == null;
  bool get canConfirmNow => isPending && DateTime.now().isAfter(confirmableAt);
  int get cooldownDaysLeft {
    if (canConfirmNow) return 0;
    final remaining = confirmableAt.difference(DateTime.now()).inDays + 1;
    return remaining < 0 ? 0 : remaining;
  }

  Duration get remainingCooldown {
    if (canConfirmNow) return Duration.zero;
    final remaining = confirmableAt.difference(DateTime.now());
    return remaining.isNegative ? Duration.zero : remaining;
  }

  Duration get totalCooldown {
    final total = confirmableAt.difference(requestedAt);
    return total.isNegative ? Duration.zero : total;
  }

  Duration get elapsedCooldown {
    if (canConfirmNow) return totalCooldown;
    final elapsed = DateTime.now().difference(requestedAt);
    if (elapsed.isNegative) return Duration.zero;
    return elapsed;
  }

  double get cooldownProgress {
    final totalSeconds = totalCooldown.inSeconds;
    if (totalSeconds <= 0) return canConfirmNow ? 1 : 0;
    final ratio = elapsedCooldown.inSeconds / totalSeconds;
    if (ratio < 0) return 0;
    if (ratio > 1) return 1;
    return ratio;
  }

  String get cooldownCountdownLabel {
    if (canConfirmNow) return '冷静期已经结束';

    final remaining = remainingCooldown;
    final roundedHours = (remaining.inMinutes / 60).ceil();
    final days = roundedHours ~/ 24;
    final hours = roundedHours % 24;
    final minutes = remaining.inMinutes.remainder(60);

    final parts = <String>[];
    if (roundedHours >= 1) {
      parts.add('$days 天');
      parts.add('$hours 小时');
    } else if (minutes > 0) {
      parts.add('$minutes 分钟');
    }

    return '还剩 ${parts.join(' ')}';
  }
}
