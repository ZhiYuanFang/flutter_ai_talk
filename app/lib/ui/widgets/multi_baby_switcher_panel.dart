import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../api/api_exceptions.dart';
import '../../providers/toast_bus.dart';
import '../../providers/user_babies_provider.dart';
import '../../theme/app_color.dart';
import '../baby_switcher_sheet.dart';
import 'app_toast.dart';
import 'settings_glass_panel.dart';

/// 设置页：多宝宝列表入口 / 切焦点 / 添加（客户端无解绑）。
///
/// staff 被分发多个宝宝时，旧版 App 仅见焦点宝宝；本面板供新版列出并切换。
class MultiBabySwitcherPanel extends ConsumerWidget {
  const MultiBabySwitcherPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(userBabiesProvider);
    final onShell = AppColor.textPrimary(context);
    final scheme = Theme.of(context).colorScheme;

    return SettingsGlassPanel(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: async.when(
          loading: () => const Padding(
            padding: EdgeInsets.all(8),
            child: Center(child: CircularProgressIndicator(strokeWidth: 2)),
          ),
          error: (e, _) => Text(
            '宝宝列表加载失败',
            style: TextStyle(color: onShell.withValues(alpha: 0.7)),
          ),
          data: (items) {
            final offerCreate = canOfferParentCreateBaby(items);
            String? focusName;
            for (final e in items) {
              if (e.isFocus) {
                focusName = e.displayName;
                break;
              }
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '我的宝宝',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 16,
                          color: onShell,
                        ),
                      ),
                    ),
                    if (items.length > 1)
                      TextButton(
                        onPressed: () =>
                            unawaited(showBabySwitcherSheet(context, ref)),
                        child: const Text('切换'),
                      ),
                    if (offerCreate)
                      TextButton(
                        onPressed: () => context.push('/settings/bind-baby'),
                        child: const Text('添加'),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  items.length <= 1
                      ? '可添加多个宝宝；App 内不可解绑。'
                      : '当前焦点：${focusName ?? '宝宝'}（共 ${items.length} 个）。旧版 App 仅见焦点宝宝。',
                  style: TextStyle(
                    fontSize: 12,
                    color: onShell.withValues(alpha: 0.65),
                  ),
                ),
                if (items.length > 1) ...[
                  const SizedBox(height: 8),
                  ...items.take(4).map((m) {
                    return ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        m.isFocus ? Icons.child_care : Icons.child_care_outlined,
                        color: m.isFocus ? scheme.primary : null,
                      ),
                      title: Text(
                        m.displayName,
                        style: TextStyle(
                          fontWeight:
                              m.isFocus ? FontWeight.w600 : FontWeight.w400,
                          color: onShell,
                        ),
                      ),
                      subtitle: m.isMerchantAssigned
                          ? Text(
                              '门店分发',
                              style: TextStyle(
                                fontSize: 11,
                                color: onShell.withValues(alpha: 0.55),
                              ),
                            )
                          : null,
                      trailing: m.isFocus
                          ? Icon(Icons.check_circle, color: scheme.primary)
                          : TextButton(
                              onPressed: () => unawaited(_focus(ref, m.deviceNo)),
                              child: const Text('切换'),
                            ),
                    );
                  }),
                  if (items.length > 4)
                    TextButton(
                      onPressed: () =>
                          unawaited(showBabySwitcherSheet(context, ref)),
                      child: Text('查看全部 ${items.length} 个'),
                    ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _focus(WidgetRef ref, String deviceNo) async {
    try {
      await focusBabyAndSync(ref, deviceNo);
      ref.showApiToast('已切换宝宝', tone: AppToastTone.success);
    } on ApiBusinessException catch (e) {
      ref.showApiToastError(e.message);
    } catch (_) {
      ref.showApiToast('切换失败，请稍后重试', tone: AppToastTone.error);
    }
  }
}
