import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../api/api_exceptions.dart';
import '../data/baby_member.dart';
import '../providers/toast_bus.dart';
import '../providers/user_babies_provider.dart';
import '../theme/app_color.dart';
import 'widgets/app_glass_overlay.dart';

/// 宝宝列表 + 切换焦点；可选「创建 / 绑定」入口（无解绑）。
Future<void> showBabySwitcherSheet(
  BuildContext context,
  WidgetRef ref, {
  bool offerAddActions = true,
}) {
  return showGlassAdaptiveBottomSheet<void>(
    context: context,
    maxHeightFraction: 0.72,
    bodyBuilder: (ctx) => _BabySwitcherBody(
      offerAddActions: offerAddActions,
      onClose: () => Navigator.pop(ctx),
    ),
  );
}

class _BabySwitcherBody extends ConsumerStatefulWidget {
  const _BabySwitcherBody({
    required this.offerAddActions,
    required this.onClose,
  });

  final bool offerAddActions;
  final VoidCallback onClose;

  @override
  ConsumerState<_BabySwitcherBody> createState() => _BabySwitcherBodyState();
}

class _BabySwitcherBodyState extends ConsumerState<_BabySwitcherBody> {
  var _busyDeviceNo = '';

  Future<void> _onSelect(BabyMemberItem item) async {
    if (item.isFocus || _busyDeviceNo.isNotEmpty) {
      widget.onClose();
      return;
    }
    setState(() => _busyDeviceNo = item.deviceNo);
    try {
      await focusBabyAndSync(ref, item.deviceNo);
      if (mounted) widget.onClose();
    } on ApiBusinessException catch (e) {
      ref.showApiToastError(e.message);
    } catch (_) {
      ref.showApiToastError('切换失败，请稍后重试');
    } finally {
      if (mounted) setState(() => _busyDeviceNo = '');
    }
  }

  @override
  Widget build(BuildContext context) {
    final babiesAsync = ref.watch(userBabiesProvider);
    final onShell = AppColor.textPrimary(context);
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '切换宝宝',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: onShell,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '历史、预测与实时同步会跟随当前焦点宝宝。',
            style: TextStyle(
              fontSize: 13,
              height: 1.35,
              color: onShell.withValues(alpha: 0.65),
            ),
          ),
          const SizedBox(height: 12),
          babiesAsync.when(
            data: (items) {
              if (items.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    '尚未绑定宝宝',
                    style: TextStyle(color: onShell.withValues(alpha: 0.7)),
                  ),
                );
              }
              return Column(
                children: [
                  for (final item in items)
                    ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                      leading: Icon(
                        item.isFocus
                            ? Icons.check_circle
                            : Icons.child_care_outlined,
                        color: item.isFocus
                            ? scheme.primary
                            : onShell.withValues(alpha: 0.45),
                      ),
                      title: Text(
                        item.displayName,
                        style: TextStyle(
                          fontWeight:
                              item.isFocus ? FontWeight.w700 : FontWeight.w500,
                          color: onShell,
                        ),
                      ),
                      subtitle: item.isMerchantAssigned
                          ? Text(
                              '门店分发',
                              style: TextStyle(
                                fontSize: 12,
                                color: onShell.withValues(alpha: 0.55),
                              ),
                            )
                          : null,
                      trailing: _busyDeviceNo == item.deviceNo
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : null,
                      onTap: _busyDeviceNo.isNotEmpty
                          ? null
                          : () => unawaited(_onSelect(item)),
                    ),
                ],
              );
            },
            loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (e, _) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Text(
                '加载失败，请下拉重试',
                style: TextStyle(color: onShell.withValues(alpha: 0.7)),
              ),
            ),
          ),
          if (widget.offerAddActions) ...[
            const SizedBox(height: 8),
            babiesAsync.maybeWhen(
              data: (items) {
                final showCreate = canOfferParentCreateBaby(items);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (showCreate)
                      TextButton.icon(
                        onPressed: () {
                          widget.onClose();
                          context.push('/settings/bind-baby');
                        },
                        icon: const Icon(Icons.add),
                        label: const Text('添加宝宝（创建或绑定）'),
                      ),
                    if (!showCreate)
                      Padding(
                        padding: const EdgeInsets.only(top: 4),
                        child: Text(
                          '门店分发的宝宝由商户台管理，App 内可切换焦点。',
                          style: TextStyle(
                            fontSize: 12,
                            color: onShell.withValues(alpha: 0.55),
                          ),
                        ),
                      ),
                  ],
                );
              },
              orElse: () => const SizedBox.shrink(),
            ),
          ],
        ],
      ),
    );
  }
}
