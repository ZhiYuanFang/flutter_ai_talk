import 'package:flutter/foundation.dart';

import '../api/gateway_json.dart';

/// 账号成员宝宝（`GET /device/app/api/user/babies` 单项）。
@immutable
class BabyMemberItem {
  const BabyMemberItem({
    required this.deviceNo,
    required this.babyName,
    required this.source,
    required this.isFocus,
  });

  final String deviceNo;
  final String babyName;
  final String source;
  final bool isFocus;

  /// 展示名：空则「宝宝」。
  String get displayName {
    final t = babyName.trim();
    return t.isEmpty ? '宝宝' : t;
  }

  /// 商户分发来源（staff 常见）。
  bool get isMerchantAssigned => source.trim() == 'merchant_assign';

  factory BabyMemberItem.fromGateway(Map<String, dynamic> raw) {
    final focusRaw = raw['isFocus'] ?? raw['is_focus'];
    final isFocus = focusRaw == true ||
        focusRaw == 1 ||
        (focusRaw is String && focusRaw.toLowerCase() == 'true');
    return BabyMemberItem(
      deviceNo: (readGatewayStr(raw, 'deviceNo', 'device_no') ?? '').trim(),
      babyName: (readGatewayStr(raw, 'babyName', 'baby_name') ?? '').trim(),
      source: (readGatewayStr(raw, 'source', 'source') ?? '').trim(),
      isFocus: isFocus,
    );
  }
}
