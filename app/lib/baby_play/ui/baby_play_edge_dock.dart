import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../data/client_usage_events.dart';
import '../../data/edge_dock_geometry.dart';
import '../../data/edge_dock_occupancy.dart';
import '../../providers/client_usage_provider.dart';
import '../../theme/app_color.dart';
import '../../ui/widgets/edge_dock_shell.dart';
import '../baby_play_store.dart';

/// 主壳幼儿娱乐入口贴边球。
class BabyPlayEdgeDock extends ConsumerStatefulWidget {
  const BabyPlayEdgeDock({
    super.key,
    this.onPointerOccupied,
    this.bottomReserve = 86,
  });

  final ValueChanged<bool>? onPointerOccupied;
  final double bottomReserve;

  static bool get isPlatformSupported {
    if (kIsWeb) return false;
    return Platform.isAndroid || Platform.isIOS;
  }

  @override
  ConsumerState<BabyPlayEdgeDock> createState() => _BabyPlayEdgeDockState();
}

class _BabyPlayEdgeDockState extends ConsumerState<BabyPlayEdgeDock> {
  final _dockController = EdgeDockController();
  EdgeDockPlacement? _placement;
  var _loaded = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadDockPosition());
  }

  @override
  void dispose() {
    _dockController.dispose();
    super.dispose();
  }

  Future<void> _loadDockPosition() async {
    final snap = await BabyPlayStore.loadDock();
    if (!mounted) return;
    setState(() {
      if (snap.isFloating) {
        _placement = EdgeDockPlacement.floating(freeCenter: snap.freeCenter!);
      } else {
        _placement = EdgeDockPlacement.edge(
          kind: EdgeDockKind.edgePeek,
          edge: snap.edge,
          along: snap.along,
        );
      }
      _loaded = true;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _placement == null) return;
      final p = _placement!;
      if (p.isFloating && p.freeCenter != null) {
        _dockController.showFloating(p.freeCenter!);
      } else {
        _dockController.showPeek(p.edge, p.along);
      }
    });
  }

  Future<void> _onPlacementChanged(EdgeDockPlacement p) async {
    _placement = p;
    if (p.isFloating && p.freeCenter != null) {
      await BabyPlayStore.saveDockFree(p.freeCenter!);
    } else {
      await BabyPlayStore.saveDockEdge(p.edge, p.along);
    }
    if (mounted) setState(() {});
  }

  Widget _buildBall(BuildContext context) {
    final onGlass = AppColor.textOnPanelGlass(context);
    final primary = AppColor.primary(context);
    return Semantics(
      button: true,
      label: '幼儿娱乐中心',
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: AppColor.panelGlassGradient(context),
          border: Border.all(color: onGlass.withValues(alpha: 0.22)),
        ),
        child: SizedBox(
          width: kDefaultEdgeDockDiameter,
          height: kDefaultEdgeDockDiameter,
          child: Icon(
            Icons.toys_outlined,
            size: 22,
            color: primary,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_loaded || _placement == null) {
      return const SizedBox.expand();
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final h = (constraints.maxHeight - widget.bottomReserve)
            .clamp(0.0, constraints.maxHeight);
        final bounds = Rect.fromLTWH(0, 0, constraints.maxWidth, h);
        return EdgeDockShell(
          bounds: bounds,
          controller: _dockController,
          initialPlacement: _placement!,
          showEngagedScrim: false,
          occupancyId: kEdgeDockOccupancyBabyPlayId,
          occupancySticky: true,
          onPlacementChanged: (p) => unawaited(_onPlacementChanged(p)),
          onPointerOccupied: widget.onPointerOccupied,
          onInteractiveTap: () {
            unawaited(
              ref
                  .read(clientUsageReporterProvider)
                  .reportEvent(ClientUsageEvents.babyPlayDockTap),
            );
            context.push('/baby-play');
          },
          child: _buildBall(context),
        );
      },
    );
  }
}
