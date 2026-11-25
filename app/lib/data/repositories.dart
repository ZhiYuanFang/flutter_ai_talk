import 'package:package_info_plus/package_info_plus.dart';

export 'feed_repository.dart';
import 'baby_member.dart';
import 'history_hourly_dual_day.dart';
import 'models.dart';
import 'user_account_profile.dart';

abstract class AuthRepository {
  Future<void> signInWithWeChat();

  Future<void> signInWithApple();

  Future<void> signInWithUsernamePassword(String account, String password);

  Future<void> registerUsername(String account, String password);

  /// 仅业务登录校验：不建立会话、不写 token。
  Future<Map<String, dynamic>?> loginUsernameBusiness(String account, String password);

  Future<void> bindUsernameWx({required String jsCode, String? platform});

  Future<void> bindApple({required String identityToken, String? platform});

  Future<void> bindWx({required String jsCode, String? platform});

  Future<void> bindUsernameDevice(String deviceNo);

  Future<void> changeUsernamePassword({required String oldPassword, required String newPassword});

  Future<void> createUsernameForWx(String account, String password);

  Future<UserAccountProfile> fetchUserProfile();

  /// 列出当前账号全部成员宝宝（含焦点）。
  Future<List<BabyMemberItem>> listBabies();

  /// 切换焦点宝宝；成功后调用方应同步本地 deviceNo 与 JWT。
  Future<String> focusBaby(String deviceNo);

  /// parent 创建虚拟宝宝；成功返回新 `deviceNo`（服务端默认切焦点）。
  Future<String> createBaby({
    required String babyName,
    required int birthdayUnixSec,
    required int sex,
  });

  Future<void> signOut();

  Future<void> deactivateAccount();
}

abstract class TrendsRepository {
  Future<List<TrendCatalogItem>> loadCatalog();

  /// [startDate]、[endDate] 为本地自然日（含起止两日）；返回 raw + 日桶。
  Future<TrendPieceBundle> loadPieceBundle(
    String eventKey,
    DateTime startDate,
    DateTime endDate,
  );

  /// 昨日 0:00 – 今日 23:59:59 单次 piece，今/昨各 24 整点桶。
  Future<HourlyDualDaySeries> loadPieceHourlyDualDay(String eventKey);
}

abstract class SettingsRepository {
  Future<BabyProfile> loadBaby();
  Future<void> saveBaby(BabyProfile profile);
}

abstract class VersionRepository {
  Future<VersionInfo?> checkForUpdate(String currentVersion);
}

/// 启动时读取真实包版本（需运行到设备/模拟器）。
Future<String> readPackageVersion() async {
  final info = await PackageInfo.fromPlatform();
  return info.version;
}
