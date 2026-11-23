import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../bootstrap/pangbao_transport_release.dart';
import '../providers/device_no_notifier.dart';
import '../providers/session_provider.dart';
import '../providers/sign_in_channel_provider.dart';
import '../providers/toast_bus.dart';
import 'session_controller.dart';

/// 运行中 refresh 明确无效：清会话附属态、置位强制登录意图，并可选 Toast。
///
/// [SessionController.signOut] 本身不置位意图；冷启动不得调用本方法。
Future<void> applyRuntimeSessionExpiryForceLogin({
  required SessionController session,
  required Future<void> Function() clearDeviceNo,
  required Future<void> Function() clearSignInChannel,
  required void Function(String message) showToast,
  Future<void> Function()? releaseTransports,
  bool toast = true,
  bool signOutIfNeeded = true,
}) async {
  if (signOutIfNeeded && session.isLoggedIn) {
    await session.signOut();
  }
  // 显式释放 WS desired，避免 refresh 结束竞态 reconnect 后空转。
  if (releaseTransports != null) {
    await releaseTransports();
  }
  await clearDeviceNo();
  await clearSignInChannel();
  session.markForceLoginAfterExpiry();
  if (toast) {
    showToast('登录已过期，请重新登录');
  }
}

Future<void> applyRuntimeSessionExpiryForceLoginFromRef(
  Ref ref, {
  bool toast = true,
  bool signOutIfNeeded = true,
}) {
  return applyRuntimeSessionExpiryForceLogin(
    session: ref.read(sessionProvider),
    clearDeviceNo: () => ref.read(deviceNoNotifierProvider.notifier).clearLocal(),
    clearSignInChannel: () => ref.read(signInChannelProvider.notifier).clear(),
    showToast: ref.showApiToastError,
    releaseTransports: () => releasePangbaoHomeTransports(ref),
    toast: toast,
    signOutIfNeeded: signOutIfNeeded,
  );
}

Future<void> applyRuntimeSessionExpiryForceLoginFromWidgetRef(
  WidgetRef ref, {
  bool toast = true,
  bool signOutIfNeeded = true,
}) {
  return applyRuntimeSessionExpiryForceLogin(
    session: ref.read(sessionProvider),
    clearDeviceNo: () => ref.read(deviceNoNotifierProvider.notifier).clearLocal(),
    clearSignInChannel: () => ref.read(signInChannelProvider.notifier).clear(),
    showToast: ref.showApiToastError,
    releaseTransports: () => releasePangbaoHomeTransports(ref),
    toast: toast,
    signOutIfNeeded: signOutIfNeeded,
  );
}
