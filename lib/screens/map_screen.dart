import 'dart:async';
import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/config/sasang_build_flags.dart';
import '../core/l10n/sasang_localizations.dart';

import '../core/theme/sasang_theme.dart';
import '../core/storage/sasang_storage.dart';
import '../core/layout/sasang_layout.dart';
import '../features/map/map_mode_selector.dart';
import '../features/map/map_preview.dart';
import '../features/map/map_repository.dart';
import '../features/map/region_map_view.dart';
import '../features/photos/photo_picker_service.dart';
import '../features/photos/north_korea_visit_gate.dart';
import '../features/photos/region_photo_album_sheet.dart';
import '../features/photos/region_photo_flow.dart';
import '../features/share/map_share_service.dart';
import '../features/share/export_progress_dialog.dart';
import '../features/state/sasang_state.dart';
import '../models/map_models.dart';
import '../widgets/ad_banner.dart';
import '../widgets/sasang_center_modal.dart';
import '../widgets/sasang_ui.dart';

enum _ExportDestination { gallery, share }

class MapScreen extends StatefulWidget {
  const MapScreen({required this.state, super.key});
  final SasangState state;

  @override
  State<MapScreen> createState() => _MapScreenState();
}

String regionDisplaySubtitle(MapRegion region, MapMode mode) {
  final provinceName = region.localizedProvinceName?.trim();
  if (provinceName != null && provinceName.isNotEmpty) return provinceName;
  final englishName = region.englishName?.trim();
  if (mode == MapMode.world &&
      englishName != null &&
      englishName.isNotEmpty &&
      englishName != region.name) {
    return englishName;
  }
  return mode == MapMode.korea ? tr('대한민국') : tr('세계 지도');
}

String _normalizeRegionSearch(String value) => value
    .trim()
    .toLowerCase()
    .replaceAll(RegExp(r'[-_·]'), ' ')
    .replaceAll(RegExp(r'\s+'), ' ');

bool regionMatchesSearchQuery(MapRegion region, String query) {
  final normalizedQuery = _normalizeRegionSearch(query);
  if (normalizedQuery.isEmpty) return false;
  return region.searchableNames.any(
    (name) => _normalizeRegionSearch(name).contains(normalizedQuery),
  );
}

class _MapScreenState extends State<MapScreen> {
  final _maps = MapRepository();
  final _picker = PhotoPickerService();
  final _northKoreaVisitGate = NorthKoreaVisitGate();
  final _search = TextEditingController();
  final Map<MapMode, RegionMapAsset> _mapAssets = {};
  late final Map<MapMode, Future<RegionMapAsset>> _mapLoads;
  late final MapShareService _shareService;
  bool _saving = false;
  bool _adShown = false;
  MapExportProgress? _exportProgress;
  MapShareFormat? _activeExportFormat;
  MapExportCancellationToken? _exportCancellationToken;
  ({RegionMapAsset map, MapMode mode})? _videoRetry;
  int _worldViewResetToken = 0;

  @override
  void initState() {
    super.initState();
    _shareService = MapShareService(widget.state.storage);
    _mapLoads = {for (final mode in MapMode.values) mode: _maps.load(mode)};
    for (final mode in MapMode.values) {
      unawaited(_rememberMapAsset(mode));
    }
  }

  Future<void> _rememberMapAsset(MapMode mode) async {
    try {
      final asset = await _mapLoads[mode]!;
      if (!mounted) return;
      setState(() => _mapAssets[mode] = asset);
    } on Object {
      // The persistent map layer presents the asset loading failure.
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_adShown && !kSasangStoreCapture) {
      _adShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _showAdSheet());
    }
  }

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _showAdSheet() => showSasangSheet<void>(
    context,
    Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const SasangSheetDragHandle(),
        const SizedBox(height: SasangSemanticSpacing.medium),
        const AdBanner(placement: AdPlacement.home),
        const SizedBox(height: SasangSemanticSpacing.small),
        Align(
          alignment: Alignment.centerRight,
          child: CupertinoButton(
            padding: const EdgeInsets.symmetric(
              horizontal: SasangSemanticSpacing.large,
              vertical: SasangSemanticSpacing.small,
            ),
            onPressed: () => Navigator.pop(context),
            child: Text(
              tr('닫기'),
              style: SasangSemanticTypography.button.copyWith(
                color: SasangSemanticColors.textPrimary,
              ),
            ),
          ),
        ),
      ],
    ),
  );

  Future<void> _pickPhoto(MapRegion region) async {
    if (_saving) return;
    final mode = widget.state.mode;
    if (!await _confirmNorthKoreaVisit(mode, region.code) || !mounted) return;
    setState(() => _saving = true);
    try {
      final photo = await pickRegionPhoto(
        context: context,
        picker: _picker,
        storage: widget.state.storage,
        mode: mode,
        region: region,
      );
      if (photo != null) widget.state.addRegionPhoto(mode, region.code, photo);
    } on Object catch (error) {
      if (mounted) _showError(tr('사진을 추가할 수 없어요'), error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<bool> _confirmNorthKoreaVisit(MapMode mode, String regionCode) async {
    while (_northKoreaVisitGate.requiresConfirmation(mode, regionCode)) {
      if (!mounted) return false;
      final attempt = _northKoreaVisitGate.confirmedCount + 1;
      final approved = await showSasangCenterConfirmDialog(
        context,
        title: northKoreaConfirmationTitle(attempt),
        message: northKoreaConfirmationMessage(attempt),
        action: northKoreaConfirmationAction(attempt),
        graphic: SasangModalGraphicKind.warning,
      );
      if (!approved) return false;
      if (_northKoreaVisitGate.registerDecision(true)) return true;
    }
    return true;
  }

  Future<void> _openRegionAlbum(MapRegion region, MapMode mode) =>
      showRegionPhotoAlbumSheet(
        context: context,
        state: widget.state,
        mode: mode,
        region: region,
        onAdd: () => _pickPhoto(region),
      );

  void _showError(String title, Object error) => showCupertinoDialog<void>(
    context: context,
    builder: (context) => CupertinoAlertDialog(
      title: Text(title),
      content: Text(error.toString()),
      actions: [
        CupertinoDialogAction(
          onPressed: () => Navigator.pop(context),
          child: Text(tr('확인')),
        ),
      ],
    ),
  );

  Future<void> _openShareSheet(RegionMapAsset map, MapMode mode) async {
    final hasPhotos = widget.state.regionPhotos.keys.any(
      (key) => key.startsWith('${mode.storageKey}:'),
    );
    if (!hasPhotos) {
      _showError(tr('공유할 여행 기록이 없어요'), tr('지도에 사진을 먼저 추가해 주세요.'));
      return;
    }
    final format = await showSasangExportFormatPicker(
      context,
      previewMode: mode,
    );
    if (format == null || !mounted) return;
    await _exportMap(map: map, mode: mode, format: format);
  }

  Future<void> _exportMap({
    required RegionMapAsset map,
    required MapMode mode,
    required MapShareFormat format,
  }) async {
    if (_exportProgress != null) return;
    final isVideo = format == MapShareFormat.video;
    final cancellationToken = isVideo ? MapExportCancellationToken() : null;
    setState(() {
      _exportProgress = const MapExportProgress(MapExportPhase.preparing);
      _activeExportFormat = format;
      _exportCancellationToken = cancellationToken;
      _videoRetry = isVideo ? (map: map, mode: mode) : null;
    });
    try {
      final result = format == MapShareFormat.image
          ? await _shareService.exportImage(
              asset: map,
              mode: mode,
              photos: widget.state.regionPhotos,
              saveToGallery: false,
            )
          : await _shareService.exportTimelineVideo(
              asset: map,
              mode: mode,
              photos: widget.state.regionPhotos,
              albums: widget.state.regionPhotoAlbums,
              cancellationToken: cancellationToken,
              onProgress: (value) {
                if (mounted && cancellationToken?.isCancelled != true) {
                  setState(() => _exportProgress = value);
                }
              },
              saveToGallery: false,
            );
      if (!mounted) return;
      setState(_clearExportState);
      await _completeExport(result, format);
    } on MapExportCancelledException {
      if (mounted) {
        setState(() {
          _exportProgress = const MapExportProgress(MapExportPhase.cancelled);
          _exportCancellationToken = null;
        });
      }
    } on Object catch (error) {
      if (!mounted) return;
      debugPrint('Map export failed: $error');
      setState(() {
        _exportProgress = const MapExportProgress(MapExportPhase.failed);
        _exportCancellationToken = null;
      });
    }
  }

  void _clearExportState() {
    _exportProgress = null;
    _activeExportFormat = null;
    _exportCancellationToken = null;
    _videoRetry = null;
  }

  void _cancelExport() {
    _exportCancellationToken?.cancel();
    setState(() {
      _exportProgress = const MapExportProgress(MapExportPhase.cancelled);
      _exportCancellationToken = null;
    });
  }

  void _retryVideoExport() {
    final retry = _videoRetry;
    if (retry == null) return;
    setState(_clearExportState);
    unawaited(
      _exportMap(
        map: retry.map,
        mode: retry.mode,
        format: MapShareFormat.video,
      ),
    );
  }

  Future<void> _completeExport(
    MapShareResult result,
    MapShareFormat format,
  ) async {
    final destination = await _showSasangExportDestinationPicker(context);
    if (destination == null || !mounted) return;
    if (destination == _ExportDestination.gallery) {
      final saved = await _shareService.saveToGallery(result.file, format);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            saved ? tr('사진 보관함에 저장했어요.') : tr('사진 보관함에 저장하지 못했어요.'),
          ),
        ),
      );
      return;
    }
    final box = context.findRenderObject() as RenderBox?;
    final origin = box == null
        ? Rect.fromLTWH(0, 0, MediaQuery.sizeOf(context).width, 1)
        : box.localToGlobal(Offset.zero) & box.size;
    await _shareService.share(result, origin);
  }

  @override
  Widget build(BuildContext context) {
    final mode = widget.state.mode;
    final map = _mapAssets[mode];
    final selected = map?.regions
        .where((region) => region.code == widget.state.selectedRegionCode)
        .firstOrNull;
    final query = _search.text.trim();
    final results = query.isEmpty || map == null
        ? const <MapRegion>[]
        : map.regions
              .where((region) => regionMatchesSearchQuery(region, query))
              .take(6)
              .toList();
    final count =
        map?.regions
            .where(
              (region) => widget.state.regionPhotos.containsKey(
                regionPhotoKey(mode, region.code),
              ),
            )
            .length ??
        0;
    final safeBottom = MediaQuery.paddingOf(context).bottom;
    final bottomOverlayOffset = sasangMapOverlayBottomOffset(safeBottom);
    return Stack(
      children: [
        Positioned.fill(
          // Each RegionMapView owns decoded ui.Image instances. Keeping both
          // layers mounted avoids decoding every saved photo again on a mode
          // round trip; IndexedStack paints only the active map.
          child: IndexedStack(
            index: mode.index,
            sizing: StackFit.expand,
            children: [
              for (final layerMode in MapMode.values)
                _PersistentMapLayer(
                  key: ValueKey(layerMode),
                  future: _mapLoads[layerMode]!,
                  mode: layerMode,
                  photos: widget.state.regionPhotos,
                  selectedRegionCode: widget.state.selectedRegionCode,
                  onSelectRegion: widget.state.selectRegion,
                  storage: widget.state.storage,
                  resetViewToken: layerMode == MapMode.world
                      ? _worldViewResetToken
                      : 0,
                ),
            ],
          ),
        ),
        SafeArea(
          minimum: const EdgeInsets.fromLTRB(
            SasangSemanticSpacing.mapOverlayInset,
            SasangSemanticSpacing.mapOverlayInset,
            SasangSemanticSpacing.mapOverlayInset,
            0,
          ),
          child: Align(
            alignment: Alignment.topCenter,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                MapTopBar(
                  count: count,
                  totalCount: map?.regions.length ?? 0,
                  mode: mode,
                  onShare: map == null
                      ? null
                      : () => _openShareSheet(map, mode),
                  onModeChanged: (next) {
                    setState(() {
                      _search.clear();
                      if (next == MapMode.world) _worldViewResetToken++;
                    });
                    widget.state.setMode(next);
                  },
                ),
                SizedBox(height: SasangSemanticSpacing.medium),
                MapSearchBar(
                  controller: _search,
                  mode: mode,
                  onChanged: (_) => setState(() {}),
                  onClear: () {
                    _search.clear();
                    setState(() {});
                  },
                ),
                if (query.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(
                      top: SasangSemanticSpacing.small,
                    ),
                    child: MapSearchResults(
                      results: results,
                      mode: mode,
                      onSelected: (region) {
                        widget.state.selectRegion(region.code);
                        _search.text = region.localizedName;
                        FocusScope.of(context).unfocus();
                      },
                    ),
                  ),
              ],
            ),
          ),
        ),
        if (map != null)
          Positioned(
            left: 24,
            right: 24,
            bottom: bottomOverlayOffset,
            child: selected == null
                ? _selectionHint()
                : _regionControl(selected, mode),
          ),
        if (_exportProgress != null)
          Positioned.fill(
            child: ExportProgressDialog(
              progress: _exportProgress!,
              format: _activeExportFormat ?? MapShareFormat.video,
              onCancel:
                  _exportCancellationToken == null ||
                      _exportProgress!.phase == MapExportPhase.encoding
                  ? null
                  : _cancelExport,
              onRetry:
                  _exportProgress!.phase == MapExportPhase.failed &&
                      _videoRetry != null
                  ? _retryVideoExport
                  : null,
              onClose:
                  _exportProgress!.phase == MapExportPhase.failed ||
                      _exportProgress!.phase == MapExportPhase.cancelled
                  ? () => setState(_clearExportState)
                  : null,
            ),
          ),
      ],
    );
  }

  Widget _selectionHint() => Align(
    child: SasangSurface(
      blur: true,
      radius: SasangSemanticRadii.radiusContentCard,
      padding: EdgeInsets.symmetric(horizontal: 17, vertical: 12),
      child: Text(
        tr('지역을 선택해 기록을 시작하세요'),
        style: SasangSemanticTypography.supporting.copyWith(
          fontWeight: FontWeight.w600,
        ),
      ),
    ),
  );

  Widget _regionControl(MapRegion region, MapMode mode) {
    final photo = widget.state.regionPhotos[regionPhotoKey(mode, region.code)];
    final photoCount =
        widget.state.regionAlbum(mode, region.code)?.photos.length ?? 0;
    return CupertinoButton(
      key: const Key('selected-region-album-button'),
      padding: EdgeInsets.zero,
      onPressed: () => _openRegionAlbum(region, mode),
      child: SasangSurface(
        blur: true,
        radius: 30,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        child: Row(
          children: [
            _PhotoThumb(uri: photo?.uri, storage: widget.state.storage),
            SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    region.localizedName,
                    overflow: TextOverflow.ellipsis,
                    style: SasangSemanticTypography.optionTitle,
                  ),
                  SizedBox(height: 2),
                  Text(
                    photoCount == 0
                        ? tr('눌러서 사진 추가')
                        : tr('$photoCount장의 여행 사진'),
                    overflow: TextOverflow.ellipsis,
                    style: SasangSemanticTypography.micro.copyWith(
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            if (photoCount > 0)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: SasangSemanticColors.accentSoft,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Text(
                  tr('$photoCount장'),
                  style: SasangSemanticTypography.micro.copyWith(
                    color: SasangSemanticColors.accentText,
                  ),
                ),
              )
            else
              Container(
                width: 38,
                height: 38,
                decoration: const BoxDecoration(
                  color: SasangColors.accent,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  CupertinoIcons.add,
                  color: CupertinoColors.white,
                  size: 21,
                ),
              ),
            SizedBox(width: 5),
            const Icon(
              CupertinoIcons.chevron_forward,
              color: SasangSemanticColors.tertiaryTextAccessible,
              size: 15,
            ),
          ],
        ),
      ),
    );
  }
}

class _PersistentMapLayer extends StatelessWidget {
  const _PersistentMapLayer({
    required this.future,
    required this.mode,
    required this.photos,
    required this.selectedRegionCode,
    required this.onSelectRegion,
    required this.storage,
    required this.resetViewToken,
    super.key,
  });

  final Future<RegionMapAsset> future;
  final MapMode mode;
  final Map<String, RegionPhoto> photos;
  final String? selectedRegionCode;
  final ValueChanged<String?> onSelectRegion;
  final SasangStorage storage;
  final int resetViewToken;

  @override
  Widget build(BuildContext context) => FutureBuilder<RegionMapAsset>(
    future: future,
    builder: (context, snapshot) {
      final asset = snapshot.data;
      if (asset != null) {
        return RegionMapView(
          asset: asset,
          mode: mode,
          photos: photos,
          selectedRegionCode: selectedRegionCode,
          onSelectRegion: onSelectRegion,
          storage: storage,
          resetViewToken: resetViewToken,
        );
      }
      if (snapshot.hasError) {
        return Center(child: Text(tr('지도를 불러오지 못했어요.')));
      }
      return Center(child: CupertinoActivityIndicator());
    },
  );
}

class _PhotoThumb extends StatefulWidget {
  const _PhotoThumb({required this.uri, required this.storage});
  final String? uri;
  final SasangStorage storage;

  @override
  State<_PhotoThumb> createState() => _PhotoThumbState();
}

class _PhotoThumbState extends State<_PhotoThumb> {
  late Future<File?> _image;

  @override
  void initState() {
    super.initState();
    _image = widget.storage.resolveImage(widget.uri);
  }

  @override
  void didUpdateWidget(covariant _PhotoThumb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.uri != widget.uri || oldWidget.storage != widget.storage) {
      _image = widget.storage.resolveImage(widget.uri);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<File?>(
    future: _image,
    builder: (context, snapshot) => ClipOval(
      child: snapshot.data == null
          ? const ColoredBox(
              color: SasangColors.accent,
              child: SizedBox(width: 42, height: 42),
            )
          : Image.file(
              snapshot.data!,
              width: 42,
              height: 42,
              fit: BoxFit.cover,
            ),
    ),
  );
}

class MapTopBar extends StatelessWidget {
  const MapTopBar({
    required this.count,
    required this.totalCount,
    required this.mode,
    required this.onShare,
    required this.onModeChanged,
    super.key,
  });

  final int count;
  final int totalCount;
  final MapMode mode;
  final VoidCallback? onShare;
  final ValueChanged<MapMode> onModeChanged;

  @override
  Widget build(BuildContext context) {
    final percentage = travelProgressPercent(count, totalCount);
    final unit = mode == MapMode.korea ? tr('지역') : tr('국가');
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Semantics(
          label: tr('현재 지도 $totalCount개 $unit 중 $count개 여행, $percentage퍼센트'),
          button: false,
          child: SasangSurface(
            key: const Key('map-record-summary'),
            blur: true,
            radius: SasangSemanticRadii.radiusPill,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: SizedBox(
              height: 38,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    tr('$count개 $unit'),
                    key: const Key('map-record-count'),
                    style: SasangSemanticTypography.micro,
                  ),
                  SizedBox(width: 6),
                  Text(
                    '·',
                    style: TextStyle(
                      color: SasangSemanticColors.tertiaryTextAccessible,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(width: 6),
                  Text(
                    '$percentage%',
                    key: const Key('map-travel-percentage'),
                    style: SasangSemanticTypography.supporting.copyWith(
                      color: SasangSemanticColors.accentText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: 38,
              height: 38,
              child: SasangSurface(
                blur: true,
                radius: SasangSemanticRadii.radiusPill,
                padding: EdgeInsets.zero,
                child: CupertinoButton(
                  key: const Key('map-share-button'),
                  padding: EdgeInsets.zero,
                  borderRadius: BorderRadius.circular(19),
                  onPressed: onShare,
                  child: const Icon(
                    CupertinoIcons.share,
                    size: 18,
                    color: SasangColors.ink,
                  ),
                ),
              ),
            ),
            SizedBox(width: SasangSemanticSpacing.small),
            MapModeSelector(
              value: mode,
              onChanged: onModeChanged,
              elevated: true,
            ),
          ],
        ),
      ],
    );
  }
}

class _ShareSheetContent extends StatelessWidget {
  const _ShareSheetContent({
    required this.title,
    required this.subtitle,
    required this.actions,
    required this.onCancel,
    super.key,
  });

  final String title;
  final String subtitle;
  final List<Widget> actions;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SasangSheetDragHandle(),
        const SizedBox(height: SasangSemanticSpacing.large),
        Row(
          children: [
            Expanded(
              child: Text(title, style: SasangSemanticTypography.sheetTitle),
            ),
            SasangSheetCloseButton(
              buttonKey: const Key('share-sheet-close'),
              onPressed: onCancel,
            ),
          ],
        ),
        const SizedBox(height: SasangSemanticSpacing.xSmall),
        Text(subtitle, style: SasangSemanticTypography.supporting),
        const SizedBox(height: SasangSemanticSpacing.large),
        for (var index = 0; index < actions.length; index++) ...[
          actions[index],
          if (index != actions.length - 1)
            const SizedBox(height: SasangSemanticSpacing.optical),
        ],
      ],
    ),
  );
}

class _ShareOptionRow extends StatelessWidget {
  const _ShareOptionRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.showDivider = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool showDivider;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: showDivider
          ? const Border(
              bottom: BorderSide(
                color: SasangSemanticColors.borderSubtle,
                width: SasangBorders.hairlineWidth,
              ),
            )
          : null,
    ),
    child: CupertinoButton(
      padding: const EdgeInsets.symmetric(
        horizontal: SasangSemanticSpacing.optical,
        vertical: SasangSemanticSpacing.medium,
      ),
      onPressed: onTap,
      child: Row(
        children: [
          Container(
            // sasang-design-exception: Compact 44dp icon badge aligned with 42dp export preview column.
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: SasangSemanticColors.accentSoft,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: SasangSemanticColors.accent, size: 20),
          ),
          const SizedBox(width: SasangSemanticSpacing.large),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: SasangSemanticTypography.optionTitle),
                const SizedBox(height: SasangSemanticSpacing.xSmall),
                Text(subtitle, style: SasangSemanticTypography.supporting),
              ],
            ),
          ),
          const SizedBox(width: SasangSemanticSpacing.small),
          const Icon(
            CupertinoIcons.chevron_forward,
            size: 15,
            color: SasangSemanticColors.textTertiary,
          ),
        ],
      ),
    ),
  );
}

Future<MapShareFormat?> showSasangExportFormatPicker(
  BuildContext context, {
  MapMode previewMode = MapMode.world,
}) => showSasangSheet<MapShareFormat>(
  context,
  _ShareSheetContent(
    key: const Key('share-format-sheet-content'),
    title: tr('여행 지도를 어떻게 남길까요?'),
    subtitle: tr('간직하고 싶은 형식을 선택해 주세요.'),
    onCancel: () => Navigator.pop(context),
    actions: [
      _ExportFormatRow(
        key: const Key('share-map-image'),
        format: MapShareFormat.image,
        previewMode: previewMode,
        title: tr('사진으로 남기기'),
        subtitle: tr('여행 비율을 담은 9:16 이미지'),
        showDivider: true,
        onTap: () => Navigator.pop(context, MapShareFormat.image),
      ),
      _ExportFormatRow(
        key: const Key('share-map-video'),
        format: MapShareFormat.video,
        previewMode: previewMode,
        title: tr('영상으로 남기기'),
        subtitle: tr('촬영일 순으로 이어지는 9:16 MP4'),
        onTap: () => Navigator.pop(context, MapShareFormat.video),
      ),
    ],
  ),
);

@Deprecated('Use showSasangExportFormatPicker for the shared custom design.')
Future<MapShareFormat?> showAdaptiveExportFormatPicker(BuildContext context) =>
    showSasangExportFormatPicker(context);

class _ExportFormatRow extends StatelessWidget {
  const _ExportFormatRow({
    required this.format,
    required this.previewMode,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.showDivider = false,
    super.key,
  });

  final MapShareFormat format;
  final MapMode previewMode;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool showDivider;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      border: showDivider
          ? const Border(
              bottom: BorderSide(
                color: SasangSemanticColors.borderSubtle,
                width: SasangBorders.hairlineWidth,
              ),
            )
          : null,
    ),
    child: CupertinoButton(
      padding: const EdgeInsets.symmetric(
        vertical: SasangSemanticSpacing.medium,
      ),
      minimumSize: const Size(double.infinity, 84),
      onPressed: onTap,
      child: Row(
        children: [
          _ExportResultPreview(format: format, mode: previewMode),
          const SizedBox(width: SasangSemanticSpacing.large),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: SasangSemanticTypography.optionTitle),
                const SizedBox(height: SasangSemanticSpacing.xSmall),
                Text(subtitle, style: SasangSemanticTypography.supporting),
              ],
            ),
          ),
          const SizedBox(width: SasangSemanticSpacing.small),
          const Icon(
            CupertinoIcons.chevron_forward,
            size: 15,
            color: SasangSemanticColors.textTertiary,
          ),
        ],
      ),
    ),
  );
}

class _ExportResultPreview extends StatelessWidget {
  const _ExportResultPreview({required this.format, required this.mode});

  final MapShareFormat format;
  final MapMode mode;

  @override
  Widget build(BuildContext context) => Container(
    key: Key('share-${format.name}-result-preview'),
    width: 42,
    height: 62,
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: const Color(0xFFF4F7F9),
      borderRadius: BorderRadius.circular(11),
      border: Border.all(color: SasangColors.border, width: .7),
    ),
    child: Stack(
      fit: StackFit.expand,
      children: [
        MapPreview(mode: mode),
        if (format == MapShareFormat.video)
          Positioned(
            left: 5,
            right: 5,
            bottom: 5,
            child: Row(
              children: [
                for (var index = 0; index < 3; index++) ...[
                  Expanded(
                    child: Container(
                      height: 3,
                      decoration: BoxDecoration(
                        color: index == 0
                            ? SasangColors.accent
                            : Colors.white.withValues(alpha: .92),
                        borderRadius: SasangRadii.pill,
                      ),
                    ),
                  ),
                  if (index != 2) SizedBox(width: 2),
                ],
              ],
            ),
          ),
      ],
    ),
  );
}

Future<_ExportDestination?> _showSasangExportDestinationPicker(
  BuildContext context,
) => showSasangSheet<_ExportDestination>(
  context,
  _ShareSheetContent(
    key: const Key('share-destination-sheet-content'),
    title: tr('내보내기 완료'),
    subtitle: tr('저장하거나 다른 앱으로 바로 공유할 수 있어요.'),
    onCancel: () => Navigator.pop(context),
    actions: [
      _ShareOptionRow(
        icon: CupertinoIcons.arrow_down_to_line,
        title: tr('사진 보관함에 저장'),
        subtitle: tr('이 기기에 한 번 저장'),
        showDivider: true,
        onTap: () => Navigator.pop(context, _ExportDestination.gallery),
      ),
      _ShareOptionRow(
        icon: CupertinoIcons.share,
        title: tr('다른 앱으로 공유'),
        subtitle: tr('Instagram 등 앱 선택'),
        onTap: () => Navigator.pop(context, _ExportDestination.share),
      ),
    ],
  ),
);

int travelProgressPercent(int visitedCount, int totalCount) {
  if (totalCount <= 0 || visitedCount <= 0) return 0;
  final safeVisitedCount = visitedCount.clamp(0, totalCount);
  return (safeVisitedCount * 100 / totalCount).floor();
}

class MapSearchBar extends StatelessWidget {
  const MapSearchBar({
    required this.controller,
    required this.mode,
    required this.onChanged,
    required this.onClear,
    super.key,
  });

  final TextEditingController controller;
  final MapMode mode;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) => TapRegion(
    onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
    child: SizedBox(
      height: 46,
      child: SasangSurface(
        blur: true,
        radius: SasangSemanticRadii.radiusPill,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: CupertinoSearchTextField(
          key: const Key('map-search-field'),
          controller: controller,
          onChanged: onChanged,
          placeholder: mode == MapMode.korea ? tr('지역 이름 검색') : tr('국가 이름 검색'),
          backgroundColor: Colors.transparent,
          itemColor: SasangSemanticColors.tertiaryTextAccessible,
          itemSize: 17,
          style: SasangSemanticTypography.body.copyWith(
            fontSize: 14,
            height: 1,
            fontWeight: FontWeight.w500,
          ),
          placeholderStyle: SasangSemanticTypography.body.copyWith(
            color: SasangSemanticColors.tertiaryTextAccessible,
            fontSize: 14,
            height: 1,
            fontWeight: FontWeight.w500,
          ),
          onSuffixTap: onClear,
        ),
      ),
    ),
  );
}

class MapSearchResults extends StatelessWidget {
  const MapSearchResults({
    required this.results,
    required this.mode,
    required this.onSelected,
    super.key,
  });

  final List<MapRegion> results;
  final MapMode mode;
  final ValueChanged<MapRegion> onSelected;

  @override
  Widget build(BuildContext context) => SasangSurface(
    blur: true,
    radius: SasangSemanticRadii.radiusSettingsGroup,
    padding: const EdgeInsets.symmetric(vertical: SasangSemanticSpacing.close),
    child: results.isEmpty
        ? SizedBox(
            key: Key('map-search-empty'),
            height: 56,
            child: Center(
              child: Text(
                tr('일치하는 지역이 없어요'),
                style: SasangSemanticTypography.supporting.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          )
        : Column(
            key: const Key('map-search-results'),
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var index = 0; index < results.length; index++) ...[
                _MapSearchResultRow(
                  region: results[index],
                  mode: mode,
                  onPressed: () => onSelected(results[index]),
                ),
                if (index != results.length - 1)
                  const Padding(
                    padding: EdgeInsets.only(left: 16),
                    child: Divider(height: 1, thickness: .6),
                  ),
              ],
            ],
          ),
  );
}

class _MapSearchResultRow extends StatelessWidget {
  const _MapSearchResultRow({
    required this.region,
    required this.mode,
    required this.onPressed,
  });

  final MapRegion region;
  final MapMode mode;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => CupertinoButton(
    key: Key('map-search-result-${region.code}'),
    padding: EdgeInsets.zero,
    pressedOpacity: .55,
    onPressed: onPressed,
    child: SizedBox(
      height: 58,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Row(
          children: [
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    region.localizedName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SasangSemanticTypography.bodyStrong.copyWith(
                      letterSpacing: -.2,
                    ),
                  ),
                  SizedBox(height: 3),
                  Text(
                    regionDisplaySubtitle(region, mode),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SasangSemanticTypography.caption.copyWith(
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(width: 12),
            const Icon(
              CupertinoIcons.chevron_forward,
              color: SasangSemanticColors.tertiaryTextAccessible,
              size: 13,
            ),
          ],
        ),
      ),
    ),
  );
}
