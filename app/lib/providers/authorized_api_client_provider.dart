import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../api/api_client.dart';
import '../config/env.dart';
import '../session/session_expiry_force_login.dart';
import 'session_provider.dart';

/// 带 Bearer 的网关请求；遇 HTTP 401 会静默刷新 token 并重试一次，失败则登出并 Toast。
final authorizedApiClientProvider = Provider<ApiClient>((ref) {
  return ApiClient(
    baseUrl: AppEnv.apiBaseUrl,
    accessTokenProvider: () => ref.read(sessionProvider).accessToken,
    onUnauthorizedRefresh: () => ref.read(sessionProvider).trySilentRefresh(),
    onUnauthorizedFailed: () async {
      final session = ref.read(sessionProvider);
      // 竞态：并发 refresh 赢家可能已写入新 access；瞬时失败也不硬登出。
      if (!session.shouldHardSignOutAfterRefreshFailure) return;

      // refresh 内可能已 signOut；硬失败仍须 Toast + 强制登录意图。
      await applyRuntimeSessionExpiryForceLoginFromRef(
        ref,
        toast: true,
      );
    },
  );
});