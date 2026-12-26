import 'dart:io';

import 'package:flutter/cupertino.dart';

import '../core/l10n/sasang_localizations.dart';

import '../core/storage/sasang_storage.dart';
import '../core/theme/sasang_theme.dart';
import '../features/map/map_mode_selector.dart';
import '../features/map/map_repository.dart';
import '../features/photos/photo_date.dart';
import '../features/photos/photo_picker_service.dart';
import '../features/photos/region_photo_album_sheet.dart';
import '../features/photos/region_photo_flow.dart';
import '../features/state/sasang_state.dart';
import '../models/map_models.dart';
import '../widgets/ad_banner.dart';
import '../widgets/sasang_center_modal.dart';

class PlacesScreen extends StatefulWidget {
  const PlacesScreen({
    required this.state,
    required this.onOpenMap,
    super.key,
    this.mapAsset,
  });
  final SasangState state;
  final VoidCallback onOpenMap;
  final Future<RegionMapAsset>? mapAsset;

  @override
  State<PlacesScreen> createState() => _PlacesScreenState();
}

class _PlacesScreenState extends State<PlacesScreen> {
  final _maps = MapRepository();
  final _picker = PhotoPickerService();
  bool _newest = true;

  Future<void> _manage(_Place item) => showRegionPhotoAlbumSheet(
    context: context,
    state: widget.state,
    mode: item.mode,
    region: item.region,
    onAdd: () => _add(item.mode, item.region),
  );

  Future<void> _add(MapMode mode, MapRegion region) async {
    final photo = await pickRegionPhoto(
      context: context,
      picker: _picker,
      storage: widget.state.storage,
      mode: mode,
      region: region,
    );
    if (photo != null) widget.state.addRegionPhoto(mode, region.code, photo);
  }

  @override
  Widget build(BuildContext context) {
    final mode = widget.state.mode;
    return ColoredBox(
      color: SasangSemanticColors.canvas,
      child: SafeArea(
        child: FutureBuilder<RegionMapAsset>(
          future: widget.mapAsset ?? _maps.load(mode),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CupertinoActivityIndicator());
            }
            final regions = {
              for (final region in snapshot.data!.regions) region.code: region,
            };
            final items = <_Place>[];
            for (final entry in widget.state.regionPhotoAlbums.entries) {
              final parts = entry.key.split(':');
              if (parts.length != 2 || parts.first != mode.storageKey) continue;
              final region = regions[parts.last];
              if (region != null && entry.value.coverPhoto != null) {
                items.add(_Place(mode, region, entry.value));
              }
            }
            items.sort((a, b) {
              final compared = a.latestDate.compareTo(b.latestDate);
              return _newest ? -compared : compared;
            });
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  key: const Key('places-filter-bar'),
                  padding: const EdgeInsets.fromLTRB(
                    SasangSemanticSpacing.pageInset,
                    SasangSemanticSpacing.large,
                    SasangSemanticSpacing.pageInset,
                    SasangSemanticSpacing.medium,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          tr('장소'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: SasangSemanticTypography.pageTitle.copyWith(
                            letterSpacing: -0.6,
                          ),
                        ),
                      ),
                      const SizedBox(width: SasangSemanticSpacing.small),
                      MapModeSelector(
                        value: mode,
                        onChanged: widget.state.setMode,
                      ),
                      if (items.isNotEmpty) ...[
                        const SizedBox(width: SasangSemanticSpacing.small),
                        _SortButton(
                          newest: _newest,
                          onPressed: () => setState(() => _newest = !_newest),
                        ),
                      ],
                    ],
                  ),
                ),
                Expanded(
                  child: items.isEmpty
                      ? _empty()
                      : ListView.builder(
                          // sasang-design-exception: Bottom 112dp inset clears floating bottom navigation bar.
                          padding: const EdgeInsets.fromLTRB(
                            SasangSemanticSpacing.pageInset,
                            SasangSemanticSpacing.xSmall,
                            SasangSemanticSpacing.pageInset,
                            112,
                          ),
                          itemCount: items.length + 1,
                          itemBuilder: (context, index) {
                            if (index == 1) {
                              return const Padding(
                                padding: EdgeInsets.fromLTRB(0, 12, 0, 20),
                                child: AdBanner(placement: AdPlacement.places),
                              );
                            }
                            final actual = index > 1 ? index - 1 : index;
                            if (actual >= items.length) {
                              return const SizedBox.shrink();
                            }
                            final item = items[actual];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 20),
                              child: CupertinoButton(
                                padding: EdgeInsets.zero,
                                minimumSize: Size.zero,
                                onPressed: () => _manage(item),
                                child: Container(
                                  key: Key('places-card-${item.region.code}'),
                                  clipBehavior: Clip.antiAlias,
                                  decoration: BoxDecoration(
                                    color: SasangSemanticColors.surface,
                                    borderRadius: SasangSemanticRadii.media,
                                    border: Border.fromBorderSide(
                                      SasangBorders.subtle,
                                    ),
                                    boxShadow: SasangElevation.low,
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    AspectRatio(
                                      aspectRatio: 1.18,
                                      child: _StoredImage(
                                        uri: item.photo.uri,
                                        storage: widget.state.storage,
                                        radius: 0,
                                      ),
                                    ),
                                    SizedBox(
                                      height: .5,
                                      child: ColoredBox(
                                        color: Color(0x1218181B),
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        13,
                                        12,
                                        13,
                                        13,
                                      ),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  item.region.localizedName,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style:
                                                      SasangSemanticTypography
                                                          .optionTitle,
                                                ),
                                              ),
                                              SizedBox(width: 8),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 3,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: SasangSemanticColors
                                                      .accentSoft,
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                ),
                                                child: Text(
                                                  tr(
                                                    '${item.album.photos.length}장',
                                                  ),
                                                  style: SasangSemanticTypography
                                                      .micro
                                                      .copyWith(
                                                        color:
                                                            SasangSemanticColors
                                                                .accentText,
                                                      ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(
                                            height:
                                                SasangSemanticSpacing.xSmall,
                                          ),
                                          Text(
                                            item.region.localizedProvinceName ??
                                                (mode == MapMode.korea
                                                    ? tr('대한민국')
                                                    : tr('해외')),
                                            style: SasangSemanticTypography
                                                .supporting
                                                .copyWith(
                                                  fontWeight: FontWeight.w600,
                                                ),
                                          ),
                                          const SizedBox(
                                            height:
                                                SasangSemanticSpacing.xSmall,
                                          ),
                                          Text(
                                            localizedPhotoDate(
                                              regionPhotoDate(
                                                item.photo.takenAt,
                                                item.photo.createdAt,
                                              ),
                                            ),
                                            style: SasangSemanticTypography
                                                .caption,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    ),
    );
  }

  Widget _empty() => LayoutBuilder(
    builder: (context, constraints) => SingleChildScrollView(
      // sasang-design-exception: Bottom 112dp inset clears floating bottom navigation bar.
      padding: const EdgeInsets.fromLTRB(
        SasangSemanticSpacing.pageInset,
        SasangSemanticSpacing.small,
        SasangSemanticSpacing.pageInset,
        112,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: (constraints.maxHeight - 120).clamp(0, double.infinity),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const SizedBox(height: SasangSemanticSpacing.large),
            Padding(
              key: const Key('places-empty-state'),
              padding: const EdgeInsets.symmetric(
                horizontal: SasangSemanticSpacing.large,
                vertical: SasangSemanticSpacing.xLarge,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SasangModalGraphic(
                    kind: SasangModalGraphicKind.emptyPlaces,
                    animate: false,
                  ),
                  const SizedBox(height: SasangSemanticSpacing.xLarge),
                  Text(
                    tr('아직 기록이 없어요'),
                    textAlign: TextAlign.center,
                    style: SasangCenterModal.titleStyle.copyWith(
                      // sasang-design-exception: 20sp optical title anchors open-canvas empty state.
                      fontSize: 20,
                    ),
                  ),
                  const SizedBox(height: SasangSemanticSpacing.small),
                  Text(
                    tr('지도에서 첫 사진을 추가해보세요.'),
                    textAlign: TextAlign.center,
                    style: SasangCenterModal.descriptionStyle,
                  ),
                  const SizedBox(height: SasangSemanticSpacing.xLarge),
                  // sasang-design-exception: Sleek 46dp centered charcoal pill CTA for open-canvas empty state.
                  SizedBox(
                    height: 46,
                    child: CupertinoButton(
                      key: const Key('places-empty-action'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: SasangSemanticSpacing.xLarge,
                      ),
                      borderRadius: SasangSemanticRadii.pill,
                      color: SasangSemanticColors.textPrimary,
                      onPressed: widget.onOpenMap,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            tr('지도에서 시작하기'),
                            style: SasangSemanticTypography.button.copyWith(
                              color: SasangSemanticColors.surface,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(width: SasangSemanticSpacing.small),
                          const Icon(
                            CupertinoIcons.arrow_right,
                            color: SasangSemanticColors.surface,
                            size: 15,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.only(top: SasangSemanticSpacing.xLarge),
              child: AdBanner(placement: AdPlacement.places),
            ),
          ],
        ),
      ),
    ),
  );
}

class _SortButton extends StatelessWidget {
  const _SortButton({required this.newest, required this.onPressed});

  final bool newest;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => CupertinoButton(
    key: const Key('places-sort-button'),
    padding: EdgeInsets.zero,
    minimumSize: Size.zero,
    onPressed: onPressed,
    child: Padding(
      key: const Key('places-sort-surface'),
      padding: const EdgeInsets.symmetric(
        horizontal: SasangSemanticSpacing.small,
        vertical: SasangSemanticSpacing.small,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            CupertinoIcons.arrow_up_arrow_down,
            size: 13,
            color: SasangSemanticColors.textSecondary,
          ),
          const SizedBox(width: SasangSemanticSpacing.close),
          Text(
            newest ? tr('최신순') : tr('오래된순'),
            style: SasangSemanticTypography.supporting.copyWith(
              color: SasangSemanticColors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ),
  );
}

class _Place {
  const _Place(this.mode, this.region, this.album);
  final MapMode mode;
  final MapRegion region;
  final RegionPhotoAlbum album;

  RegionPhoto get photo => album.coverPhoto!;

  DateTime get latestDate => album.photos
      .map((photo) => regionPhotoDate(photo.takenAt, photo.createdAt))
      .reduce((a, b) => a.isAfter(b) ? a : b);
}

class _StoredImage extends StatelessWidget {
  const _StoredImage({
    required this.uri,
    required this.storage,
    required this.radius,
  });
  final String uri;
  final SasangStorage storage;
  final double radius;

  @override
  Widget build(BuildContext context) => FutureBuilder<File?>(
    future: storage.resolveImage(uri),
    builder: (context, snapshot) => ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: snapshot.data == null
          ? const ColoredBox(color: Color(0xFFF4F4F5))
          : Image.file(
              snapshot.data!,
              width: double.infinity,
              fit: BoxFit.cover,
            ),
    ),
  );
}
