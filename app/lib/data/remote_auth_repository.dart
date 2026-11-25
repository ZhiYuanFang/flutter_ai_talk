import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../apple/apple_sign_in_client.dart';
import '../api/api_client.dart';
import '../api/api_exceptions.dart';
import '../api/gateway_json.dart';
import '../config/env.dart';
import '../providers/device_no_notifier.dart';
import '../providers/session_provider.dart';
import '../providers/sign_in_channel_provider.dart';
import '../wechat/wechat_auth_client.dart';
import '../wechat/wechat_auth_exception.dart';
import '../providers/authorized_api_client_provider.dart';
import '../session/credential_history_store.dart';
import '../session/session_device_token_sync.dart';
import 'baby_member.dart';
import 'user_account_profile.dart';
import 'repositories.dart' show AuthRepository;

/// 网关 `POST /device/app/api/login`；请求体字段 `jsCode`（微信临时 code）来自 [weChatAuthGetter]、`WX_LOGIN_CODE` 或 [wxCodeOverride]。
class RemoteAuthRepository implements AuthRepository {
  RemoteAuthRepository(
    this._ref, {
    String? wxCodeOverride,
    WeChatAuthClient? Function()? weChatAuthGetter,
  })  : _wxCodeOverride = wxCodeOverride,
        _weChatAuthGetter = weChatAuthGetter;

  final Ref _ref;
  final String? _wxCodeOverride;
  final WeChatAuthClient? Function()? _weChatAuthGetter;

  static String get _platform {
    if (kIsWeb) return 'web';
    return switch (defaultTargetPlatform) {
      TargetPlatform.iOS => 'ios',
      _ => 'android',
    };
  }

  ApiClient get _anon => ApiClient(
        baseUrl: AppEnv.apiBaseUrl,
        accessTokenProvider: () => null,
      );

  ApiClient get _api => _ref.read(authorizedApiClientProvider);

  static String _normalizeAccount(String account) => account.trim().toLowerCase();

  @override
  Future<void> signInWithWeChat() async {
    String? wxCode = _wxCodeOverride;
    if (wxCode == null || wxCode.isEmpty) {
      final client = _weChatAuthGetter?.call();
      if (client != null) {
        try {
          wxCode = await client.obtainWxCode();
        } on WeChatAuthCanceledException catch (e) {
          throw ApiBusinessException(-1, e.message);
        } on WeChatAuthException catch (e) {
          throw ApiBusinessException(-1, e.message);
        } catch (_) {
          throw ApiBusinessException(
            -1,
            '微信授权失败，请检查 WECHAT_APP_ID、WECHAT_UNIVERSAL_LINK 与 iOS Associated Domains 配置',
          );
        }
      }
    }
    if (wxCode == null || wxCode.isEmpty) {
      wxCode = AppEnv.wxLoginCode;
    }
    if (wxCode.isEmpty) {
      throw ApiBusinessException(
        -1,
        '缺少微信登录凭证：请配置 WECHAT_APP_ID 并安装微信，或配置网页授权参数，或使用 --dart-define=WX_LOGIN_CODE 联调',
      );
    }
    final data = await _anon.postJsonEnvelope(
      '/device/app/api/login',
      {'jsCode': wxCode, 'platform': _platform},
      withAuthorization: false,
    );
    await _persistLoginData(data);
    await _ref.read(signInChannelProvider.notifier).setWechat();
  }

  @override
  Future<void> signInWithApple() async {
    final identityToken = await obtainAppleIdentityToken();
    final data = await _anon.postJsonEnvelope(
      '/device/app/api/apple_login',
      {
        'identityToken': identityToken,
        'platform': 'ios',
      },
      withAuthorization: false,
    );
    await _persistLoginData(data);
    await _ref.read(signInChannelProvider.notifier).setApple();
  }

  @override
  Future<void> signInWithUsernamePassword(String account, String password) async {
    final data = await _anon.postJsonEnvelope(
      '/device/app/api/username_login',
      {
        'account': _normalizeAccount(account),
        'password': password,
      },
      withAuthorization: false,
    );
    await rememberSuccessfulLogin(_normalizeAccount(account), password);
    await _persistLoginData(data);
    await _ref.read(signInChannelProvider.notifier).setUsername();
  }

  @override
  Future<void> registerUsername(String account, String password) async {
    await _anon.postJsonEnvelope(
      '/device/app/api/user/username/register',
      {
        'account': _normalizeAccount(account),
        'password': password,
      },
      withAuthorization: false,
    );
  }

  @override
  Future<Map<String, dynamic>?> loginUsernameBusiness(String account, String password) {
    return _anon.postJsonEnvelope(
      '/device/app/api/user/username/login',
      {
        'account': _normalizeAccount(account),
        'password': password,
      },
      withAuthorization: false,
    );
  }

  @override
  Future<void> bindUsernameWx({required String jsCode, String? platform}) async {
    await _api.postJsonEnvelope(
      '/device/app/api/user/username/bindwx',
      {
        'jsCode': jsCode,
        'platform': (platform == null || platform.isEmpty) ? _platform : platform,
      },
      withAuthorization: true,
    );
  }

  @override
  Future<void> bindApple({required String identityToken, String? platform}) async {
    await _api.postJsonEnvelope(
      '/device/app/api/user/apple/bind',
      {
        'identityToken': identityToken,
        'platform': (platform == null || platform.isEmpty) ? 'ios' : platform,
      },
      withAuthorization: true,
    );
  }

  @override
  Future<void> bindWx({required String jsCode, String? platform}) async {
    await _api.postJsonEnvelope(
      '/device/app/api/user/wx/bindwx',
      {
        'jsCode': jsCode,
        'platform': (platform == null || platform.isEmpty) ? _platform : platform,
      },
      withAuthorization: true,
    );
  }

  @override
  Future<void> bindUsernameDevice(String deviceNo) async {
    await _api.postJsonEnvelope(
      '/device/app/api/user/username/bind_device',
      {'deviceNo': deviceNo},
      withAuthorization: true,
    );
    final normalized = deviceNo.trim();
    if (normalized.isEmpty) return;

    final synced = await ensureAccessTokenHasDeviceNo(_ref, localDeviceNo: normalized);
    if (!synced) {
      throw ApiBusinessException(-1, '会话刷新失败，请重新登录后再试');
    }
    await _ref.read(deviceNoNotifierProvider.notifier).setLocal(normalized);
  }

  @override
  Future<void> changeUsernamePassword({required String oldPassword, required String newPassword}) async {
    await _api.postJsonEnvelope(
      '/device/app/api/user/username/change_password',
      {
        'oldPassword': oldPassword,
        'newPassword': newPassword,
      },
      withAuthorization: true,
    );
  }

  @override
  Future<UserAccountProfile> fetchUserProfile() async {
    final data = await _api.getEnvelope('/device/app/api/user/profile');
    if (data == null) {
      throw ApiBusinessException(-1, '用户 profile 为空');
    }
    return UserAccountProfile.fromGateway(data);
  }

  @override
  Future<List<BabyMemberItem>> listBabies() async {
    final data = await _api.getEnvelope('/device/app/api/user/babies');
    final raw = data?['items'];
    if (raw is! List) return const [];
    final out = <BabyMemberItem>[];
    for (final item in raw) {
      if (item is Map) {
        final m = Map<String, dynamic>.from(item);
        final parsed = BabyMemberItem.fromGateway(m);
        if (parsed.deviceNo.isNotEmpty) out.add(parsed);
      }
    }
    return out;
  }

  @override
  Future<String> focusBaby(String deviceNo) async {
    final no = deviceNo.trim();
    if (no.isEmpty) {
      throw ApiBusinessException(-1, 'deviceNo 不能为空');
    }
    final data = await _api.postJsonEnvelope(
      '/device/app/api/user/babies/focus',
      {'deviceNo': no},
      withAuthorization: true,
    );
    return readGatewayStr(data ?? const {}, 'deviceNo', 'device_no') ?? no;
  }

  @override
  Future<String> createBaby({
    required String babyName,
    required int birthdayUnixSec,
    required int sex,
  }) async {
    final data = await _api.postJsonEnvelope(
      '/device/app/api/user/babies/create',
      {
        'babyName': babyName.trim(),
        'birthday': birthdayUnixSec,
        'sex': sex,
      },
      withAuthorization: true,
    );
    final dn = readGatewayStr(data ?? const {}, 'deviceNo', 'device_no');
    if (dn == null || dn.isEmpty) {
      throw ApiBusinessException(-1, '创建成功但未返回宝宝信息');
    }
    return dn;
  }

  @override
  Future<void> createUsernameForWx(String account, String password) async {
    await _api.postJsonEnvelope(
      '/device/app/api/user/wx/create_username',
      {
        'account': _normalizeAccount(account),
        'password': password,
      },
      withAuthorization: true,
    );
  }

  Future<void> _persistLoginData(Map<String, dynamic>? data) async {
    if (data == null) {
      throw ApiBusinessException(-1, '登录成功但 data 为空');
    }
    final at = readGatewayStr(data, 'accessToken', 'access_token');
    final rt = readGatewayStr(data, 'refreshToken', 'refresh_token');
    if (at == null || at.isEmpty) {
      throw ApiBusinessException(-1, '登录响应缺少 accessToken');
    }
    if (rt == null || rt.isEmpty) {
      throw ApiBusinessException(-1, '登录响应缺少 refreshToken');
    }
    await _ref.read(sessionProvider).persistTokens(accessToken: at, refreshToken: rt);
    final dn = readGatewayStr(data, 'deviceNo', 'device_no');
    final n = _ref.read(deviceNoNotifierProvider.notifier);
    if (dn != null && dn.isNotEmpty) {
      await n.setLocal(dn);
    } else {
      await n.clearLocal();
    }
  }

  @override
  Future<void> signOut() async {}

  @override
  Future<void> deactivateAccount() async {
    await _api.postJsonEnvelope(
      '/device/app/api/user/deactivate',
      {},
      withAuthorization: true,
    );
  }
}
