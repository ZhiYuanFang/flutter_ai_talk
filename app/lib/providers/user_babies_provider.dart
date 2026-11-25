import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/baby_member.dart';
import '../session/session_device_token_sync.dart';
import 'device_no_notifier.dart';
import 'repositories.dart';
import 'session_provider.dart';
import 'settings_baby.dart';

/// 当前账号成员宝宝列表。
///
/// 兼容说明：新 App 列出全部成员并切换焦点；旧 App 仅见登录返回的标量焦点
/// `deviceNo`。staff 多宝宝由商户分发，旧客户端仍只读写默认焦点。
/// 详见 `docs/multi-baby-compat.md`。
final userBabiesProvider = FutureProvider<List<BabyMemberItem>>((ref) async {
  if (!ref.watch(sessionProvider).isLoggedIn) {
    return const [];
  }
  // 焦点变化后刷新列表里的 isFocus。
  ref.watch(
    deviceNoNotifierProvider.select(
      (v) => v.asData?.value?.trim() ?? '',
    ),
  );
  return ref.read(authRepositoryProvider).listBabies();
});

/// 是否更像 parent（可展示「创建宝宝」）：空列表或存在非商户分发成员。
bool canOfferParentCreateBaby(List<BabyMemberItem> items) {
  if (items.isEmpty) return true;
  return items.any((e) => !e.isMerchantAssigned);
}

/// 切换焦点：调 focus API → 对齐 JWT → 写本地 deviceNo → 重连历史 SSE。
///
/// [homeHistoryProvider] 已监听 deviceNo 变化并 bootstrap，此处不再重复。
Future<void> focusBabyAndSync(WidgetRef ref, String deviceNo) async {
  final no = deviceNo.trim();
  if (no.isEmpty) return;
  final focused = await ref.read(authRepositoryProvider).focusBaby(no);
  final synced =
      await ensureAccessTokenHasDeviceNoFromWidget(ref, localDeviceNo: focused);
  if (!synced) {
    throw StateError('会话刷新失败，请重新登录后再试');
  }
  await ref.read(deviceNoNotifierProvider.notifier).setLocal(focused);
  ref.invalidate(settingsBabyProvider);
  ref.invalidate(userBabiesProvider);
  unawaited(
    ref.read(feedRepositoryProvider).reconnectHistoryWebSocket(resetStrike: true),
  );
}

/// parent 创建虚拟宝宝后同步本地焦点与 SSE（服务端默认切到新宝宝）。
Future<String> createBabyAndSync(
  WidgetRef ref, {
  required String babyName,
  required int birthdayUnixSec,
  required int sex,
}) async {
  final dn = await ref.read(authRepositoryProvider).createBaby(
        babyName: babyName,
        birthdayUnixSec: birthdayUnixSec,
        sex: sex,
      );
  final synced =
      await ensureAccessTokenHasDeviceNoFromWidget(ref, localDeviceNo: dn);
  if (!synced) {
    throw StateError('会话刷新失败，请重新登录后再试');
  }
  await ref.read(deviceNoNotifierProvider.notifier).setLocal(dn);
  ref.invalidate(settingsBabyProvider);
  ref.invalidate(userBabiesProvider);
  unawaited(
    ref.read(feedRepositoryProvider).reconnectHistoryWebSocket(resetStrike: true),
  );
  return dn;
}
