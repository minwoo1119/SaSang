import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sasang/features/backup/backup_progress_dialog.dart';
import 'package:sasang/features/map/map_mode_selector.dart';
import 'package:sasang/features/map/map_repository.dart';
import 'package:sasang/features/map/region_map_view.dart';
import 'package:sasang/features/photos/north_korea_visit_gate.dart';
import 'package:sasang/features/share/export_progress_dialog.dart';
import 'package:sasang/features/share/map_share_service.dart';
import 'package:sasang/features/state/sasang_state.dart';
import 'package:sasang/core/storage/sasang_storage.dart';
import 'package:sasang/core/theme/sasang_theme.dart';
import 'package:sasang/models/map_models.dart';
import 'package:sasang/screens/map_screen.dart';
import 'package:sasang/screens/more_screen.dart';
import 'package:sasang/screens/places_screen.dart';
import 'package:sasang/widgets/sasang_center_modal.dart';
import 'package:sasang/widgets/sasang_ui.dart';

late Map<MapMode, RegionMapAsset> _previewAssets;

void main() {
  setUpAll(() async {
    final loader = FontLoader('SUIT')
      ..addFont(rootBundle.load('assets/fonts/SUIT-Heavy.ttf'));
    final iconLoader = FontLoader('packages/cupertino_icons/CupertinoIcons')
      ..addFont(
        rootBundle.load('packages/cupertino_icons/assets/CupertinoIcons.ttf'),
      );
    final loaded = await Future.wait([
      loader.load(),
      iconLoader.load(),
      MapRepository().load(MapMode.korea),
      MapRepository().load(MapMode.world),
    ]);
    _previewAssets = {
      MapMode.korea: loaded[2] as RegionMapAsset,
      MapMode.world: loaded[3] as RegionMapAsset,
    };
  });

  const progressCaptures = [
    (name: 'preparing', progress: MapExportProgress(MapExportPhase.preparing)),
    (
      name: 'rendering',
      progress: MapExportProgress(MapExportPhase.rendering, .42),
    ),
    (name: 'saving', progress: MapExportProgress(MapExportPhase.encoding)),
    (name: 'failed', progress: MapExportProgress(MapExportPhase.failed)),
  ];

  for (final capture in progressCaptures) {
    testWidgets('captures export progress ${capture.name}', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: _reviewTheme(),
          home: Scaffold(
            body: Stack(
              children: [
                const Positioned.fill(child: _MapBackdrop()),
                ExportProgressDialog(
                  progress: capture.progress,
                  format: MapShareFormat.video,
                  onCancel:
                      capture.progress.phase == MapExportPhase.preparing ||
                          capture.progress.phase == MapExportPhase.rendering
                      ? () {}
                      : null,
                  onRetry: capture.progress.phase == MapExportPhase.failed
                      ? () {}
                      : null,
                  onClose: capture.progress.phase == MapExportPhase.failed
                      ? () {}
                      : null,
                ),
              ],
            ),
          ),
        ),
      );

      await expectLater(
        find.byType(Scaffold),
        matchesGoldenFile('goldens/export_progress_${capture.name}.png'),
      );
    });
  }

  testWidgets('captures backup progress', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: _reviewTheme(),
        home: const Scaffold(
          body: Stack(
            children: [
              Positioned.fill(child: _MapBackdrop()),
              BackupProgressDialog(),
            ],
          ),
        ),
      ),
    );

    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/backup_progress.png'),
    );
  });

  testWidgets('captures North Korea confirmation', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: _reviewTheme(),
        home: Builder(
          builder: (context) => Scaffold(
            body: Stack(
              children: [
                const Positioned.fill(child: _MapBackdrop()),
                Center(
                  child: CupertinoButton(
                    onPressed: () => showSasangCenterConfirmDialog(
                      context,
                      title: northKoreaConfirmationTitle(1),
                      message: northKoreaConfirmationMessage(1),
                      action: northKoreaConfirmationAction(1),
                      graphic: SasangModalGraphicKind.warning,
                    ),
                    child: const Text('북한 선택'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('북한 선택'));
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(Overlay),
      matchesGoldenFile('goldens/north_korea_confirmation.png'),
    );
  });

  testWidgets('captures the Sasang export format sheet', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: _reviewTheme(platform: TargetPlatform.android),
        home: Builder(
          builder: (context) => Scaffold(
            body: Stack(
              children: [
                const Positioned.fill(child: _MapBackdrop()),
                Center(
                  child: CupertinoButton(
                    onPressed: () => showSasangExportFormatPicker(context),
                    child: const Text('내보내기'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('내보내기'));
    await tester.pump();
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(seconds: 2)),
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();

    await expectLater(
      find.byType(Overlay),
      matchesGoldenFile('goldens/adaptive_export_format_picker.png'),
    );
  });

  testWidgets('captures the owned map sheet', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: _reviewTheme(platform: TargetPlatform.iOS),
        routes: {'/map-store': (_) => const SizedBox.shrink()},
        home: Scaffold(
          body: Stack(
            children: [
              const Positioned.fill(child: _MapBackdrop()),
              Center(
                child: MapModeSelector(
                  value: MapMode.korea,
                  onChanged: _ignoreMapMode,
                  previewAssets: _previewAssets,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.tap(find.byType(MapModeSelector));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump();

    await expectLater(
      find.byType(Overlay),
      matchesGoldenFile('goldens/owned_map_sheet.png'),
    );
  });

  testWidgets('captures the current map floating controls', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 220));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: _reviewTheme(platform: TargetPlatform.iOS),
        home: Scaffold(
          body: ColoredBox(
            color: const Color(0xFFF4F7F9),
            child: SafeArea(
              minimum: const EdgeInsets.all(16),
              child: Align(
                alignment: Alignment.topCenter,
                child: MapTopBar(
                  count: 3,
                  totalCount: 161,
                  mode: MapMode.korea,
                  onShare: _ignoreVoid,
                  onModeChanged: _ignoreMapMode,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/map_floating_controls.png'),
    );
  });

  testWidgets('captures Phase 4-A map search and zoom controls', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    const asset = RegionMapAsset(
      version: 'golden',
      width: 360,
      height: 520,
      regions: [
        MapRegion(
          code: '11680',
          name: '강남구',
          provinceName: '서울특별시',
          geometryType: 'Polygon',
          polygonCount: 1,
          bounds: RegionBounds(x: 70, y: 120, width: 220, height: 260),
          pathData: 'M 70 120 L 290 120 L 290 380 L 70 380 Z',
        ),
      ],
    );
    final storage = _ReviewStorage();

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: _reviewTheme(platform: TargetPlatform.iOS),
        home: Scaffold(
          body: Stack(
            children: [
              RegionMapView(
                asset: asset,
                mode: MapMode.korea,
                photos: const {},
                selectedRegionCode: null,
                onSelectRegion: (_) {},
                storage: storage,
              ),
              SafeArea(
                minimum: const EdgeInsets.all(
                  SasangSemanticSpacing.mapOverlayInset,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    MapTopBar(
                      count: 3,
                      totalCount: 161,
                      mode: MapMode.korea,
                      onShare: _ignoreVoid,
                      onModeChanged: _ignoreMapMode,
                    ),
                    SizedBox(height: SasangSemanticSpacing.medium),
                    MapSearchBar(
                      controller: controller,
                      mode: MapMode.korea,
                      onChanged: (_) {},
                      onClear: controller.clear,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();

    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/map_search_and_zoom_controls.png'),
    );
  });

  testWidgets('captures the Phase 4-A places photo card', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final storage = _ReviewStorage();
    final state = SasangState(storage);
    state.addRegionPhoto(
      MapMode.korea,
      '11680',
      const RegionPhoto(
        id: 'golden-photo',
        uri: 'fixed://photo',
        width: 1200,
        height: 900,
        scale: 1,
        offsetX: 0,
        offsetY: 0,
        createdAt: '2026-11-18T00:00:00Z',
        takenAt: '2026-11-18',
      ),
    );
    final mapAsset = Future.value(
      const RegionMapAsset(
        version: 'golden',
        width: 360,
        height: 520,
        regions: [
          MapRegion(
            code: '11680',
            name: '강남구',
            provinceName: '서울특별시',
            geometryType: 'Polygon',
            polygonCount: 1,
            bounds: RegionBounds(x: 0, y: 0, width: 10, height: 10),
            pathData: 'M 0 0 L 10 0 L 10 10 Z',
          ),
        ],
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: _reviewTheme(platform: TargetPlatform.iOS),
        home: Scaffold(
          backgroundColor: SasangSemanticColors.canvasSubtle,
          body: PlacesScreen(
            state: state,
            onOpenMap: _ignoreVoid,
            mapAsset: mapAsset,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/places_photo_card.png'),
    );
  });

  testWidgets('captures the current settings group cards', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final state = SasangState(SasangStorage());
    addTearDown(state.dispose);
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: _reviewTheme(platform: TargetPlatform.iOS),
        home: Scaffold(body: MoreScreen(state: state)),
      ),
    );
    await tester.pump();

    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/settings_group_cards.png'),
    );
  });

  testWidgets('captures current primary button states', (tester) async {
    await tester.binding.setSurfaceSize(const Size(390, 240));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: _reviewTheme(platform: TargetPlatform.iOS),
        home: const Scaffold(
          body: Padding(
            padding: EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                SasangPrimaryButton(label: '다음', onPressed: _ignoreVoid),
                SizedBox(height: 16),
                SasangPrimaryButton(label: '출시 예정', onPressed: null),
              ],
            ),
          ),
        ),
      ),
    );

    await expectLater(
      find.byType(Scaffold),
      matchesGoldenFile('goldens/primary_button_states.png'),
    );
  });
}

class _ReviewStorage extends SasangStorage {
  @override
  Future<File?> resolveImage(String? uri) async => null;

  @override
  Future<void> writePhotoAlbums(Map<String, RegionPhotoAlbum> albums) async {}
}

void _ignoreMapMode(MapMode value) {}

void _ignoreVoid() {}

ThemeData _reviewTheme({TargetPlatform? platform}) => ThemeData(
  platform: platform,
  fontFamily: 'SUIT',
  cupertinoOverrideTheme: const CupertinoThemeData(
    textTheme: CupertinoTextThemeData(
      textStyle: TextStyle(fontFamily: 'SUIT'),
      actionTextStyle: TextStyle(fontFamily: 'SUIT'),
      navTitleTextStyle: TextStyle(fontFamily: 'SUIT'),
    ),
  ),
);

class _MapBackdrop extends StatelessWidget {
  const _MapBackdrop();

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xFFFAFAFA),
    child: Stack(
      children: [
        Positioned.fill(child: CustomPaint(painter: _MapBackdropPainter())),
        const SafeArea(
          minimum: EdgeInsets.all(16),
          child: Align(
            alignment: Alignment.topLeft,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.all(Radius.circular(19)),
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 13, vertical: 10),
                child: Text(
                  '3개 지역  ·  2%',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}

class _MapBackdropPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFFE4E4E7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    final path = Path()
      ..moveTo(size.width * .18, size.height * .28)
      ..quadraticBezierTo(
        size.width * .55,
        size.height * .12,
        size.width * .76,
        size.height * .35,
      )
      ..quadraticBezierTo(
        size.width * .88,
        size.height * .56,
        size.width * .61,
        size.height * .68,
      )
      ..quadraticBezierTo(
        size.width * .32,
        size.height * .76,
        size.width * .16,
        size.height * .5,
      )
      ..close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
