enum PunishmentType { wechatTransfer, pushups, pullups, squats }

extension PunishmentTypeExtension on PunishmentType {
  String get displayName {
    switch (this) {
      case PunishmentType.wechatTransfer:
        return '微信转账';
      case PunishmentType.pushups:
        return '俯卧撑';
      case PunishmentType.pullups:
        return '引体向上';
      case PunishmentType.squats:
        return '深蹲';
    }
  }

  String get unit {
    switch (this) {
      case PunishmentType.wechatTransfer:
        return '元';
      case PunishmentType.pushups:
      case PunishmentType.pullups:
      case PunishmentType.squats:
        return '个';
    }
  }

  int get defaultAmount {
    switch (this) {
      case PunishmentType.wechatTransfer:
        return 100;
      case PunishmentType.pushups:
        return 50;
      case PunishmentType.pullups:
        return 20;
      case PunishmentType.squats:
        return 100;
    }
  }

  String get icon {
    switch (this) {
      case PunishmentType.wechatTransfer:
        return '💰';
      case PunishmentType.pushups:
        return '💪';
      case PunishmentType.pullups:
        return '🏋️';
      case PunishmentType.squats:
        return '🦵';
    }
  }

  String get instructions {
    switch (this) {
      case PunishmentType.wechatTransfer:
        return '请使用微信向惩罚账户转账，截图作为证据上传。';
      case PunishmentType.pushups:
        return '请完成规定数量的俯卧撑，录制视频或拍照作为证据上传。';
      case PunishmentType.pullups:
        return '请完成规定数量的引体向上，录制视频或拍照作为证据上传。';
      case PunishmentType.squats:
        return '请完成规定数量的深蹲，录制视频或拍照作为证据上传。';
    }
  }
}

class PunishmentRecord {
  String id;
  DateTime timestamp;
  PunishmentType type;
  int amount;
  String? evidencePath;
  String? cloudEvidenceUrl;
  bool isEmergency;
  String sessionId;
  String notes;

  PunishmentRecord({
    required this.id,
    required this.timestamp,
    required this.type,
    required this.amount,
    this.evidencePath,
    this.cloudEvidenceUrl,
    this.isEmergency = false,
    required this.sessionId,
    this.notes = '',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'timestamp': timestamp.millisecondsSinceEpoch,
      'type': type.index,
      'amount': amount,
      'evidencePath': evidencePath,
      'cloudEvidenceUrl': cloudEvidenceUrl,
      'isEmergency': isEmergency ? 1 : 0,
      'sessionId': sessionId,
      'notes': notes,
    };
  }

  factory PunishmentRecord.fromMap(Map<String, dynamic> map) {
    return PunishmentRecord(
      id: map['id'] as String,
      timestamp:
          DateTime.fromMillisecondsSinceEpoch(map['timestamp'] as int),
      type: PunishmentType.values[map['type'] as int],
      amount: map['amount'] as int,
      evidencePath: map['evidencePath'] as String?,
      cloudEvidenceUrl: map['cloudEvidenceUrl'] as String?,
      isEmergency: (map['isEmergency'] as int) == 1,
      sessionId: map['sessionId'] as String,
      notes: map['notes'] as String? ?? '',
    );
  }

  PunishmentRecord copyWith({
    String? id,
    DateTime? timestamp,
    PunishmentType? type,
    int? amount,
    String? evidencePath,
    String? cloudEvidenceUrl,
    bool? isEmergency,
    String? sessionId,
    String? notes,
  }) {
    return PunishmentRecord(
      id: id ?? this.id,
      timestamp: timestamp ?? this.timestamp,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      evidencePath: evidencePath ?? this.evidencePath,
      cloudEvidenceUrl: cloudEvidenceUrl ?? this.cloudEvidenceUrl,
      isEmergency: isEmergency ?? this.isEmergency,
      sessionId: sessionId ?? this.sessionId,
      notes: notes ?? this.notes,
    );
  }
}
