import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/l10n/sasang_localizations.dart';
import '../core/theme/sasang_theme.dart';
import '../features/map/map_preview.dart';
import '../features/map/map_repository.dart';
import '../models/map_models.dart';
import '../widgets/sasang_ui.dart';

class MapStoreProduct {
  const MapStoreProduct({
    required this.code,
    required this.name,
    required this.description,
    required this.priceWon,
  });

  final String code;
  final String name;
  final String description;
  final int priceWon;

  String get priceLabel => '₩${priceWon ~/ 1000},000';
}

int mapStorePriceFor(MapRegion region) {
  final geometryDetail = region.pathData.length;
  if (geometryDetail > 1200) return 5000;
  if (geometryDetail > 600) return 4000;
  if (geometryDetail > 300) return 3000;
  return 2000;
}

List<MapStoreProduct> mapStoreProducts(RegionMapAsset asset) {
  final products = asset.regions
      .map(
        (region) => MapStoreProduct(
          code: region.code,
          name: tr('${region.localizedName} 지도'),
          description: region.polygonCount > 1
              ? tr('본토와 섬을 포함해 지역별로 기록해요')
              : tr('지역별로 여행 사진을 기록해요'),
          priceWon: mapStorePriceFor(region),
        ),
      )
      .toList(growable: false);
  products.sort((a, b) => a.name.compareTo(b.name));
  return products;
}

List<MapStoreProduct> filterMapStoreProducts(
  List<MapStoreProduct> products,
  String query,
) {
  final normalizedQuery = query.trim().toLowerCase();
  if (normalizedQuery.isEmpty) return products;
  return products
      .where(
        (product) =>
            product.name.toLowerCase().contains(normalizedQuery) ||
            product.code.toLowerCase().contains(normalizedQuery) ||
            product.description.toLowerCase().contains(normalizedQuery),
      )
      .toList(growable: false);
}

class MapStoreScreen extends StatefulWidget {
  const MapStoreScreen({super.key, this.mapAsset});

  final Future<RegionMapAsset>? mapAsset;

  @override
  State<MapStoreScreen> createState() => _MapStoreScreenState();
}

class _MapStoreScreenState extends State<MapStoreScreen> {
  static final _maps = MapRepository();
  late final Future<RegionMapAsset> _mapAsset =
      widget.mapAsset ?? _maps.load(MapMode.world);
  String _query = '';

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: SasangSemanticColors.canvasSubtle,
    appBar: CupertinoNavigationBar(
      automaticallyImplyLeading: false,
      leading: Navigator.of(context).canPop()
          ? CupertinoNavigationBarBackButton(
              color: SasangSemanticColors.textPrimary,
              onPressed: () => Navigator.maybePop(context),
            )
          : null,
      backgroundColor: SasangSemanticColors.canvasSubtle.withValues(alpha: .96),
      border: const Border(
        bottom: BorderSide(
          color: SasangSemanticColors.borderSubtle,
          width: SasangBorders.hairlineWidth,
        ),
      ),
      middle: Text(
        tr('지도 상점'),
        style: SasangSemanticTypography.navigationTitle,
      ),
    ),
    body: FutureBuilder<RegionMapAsset>(
      future: _mapAsset,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CupertinoActivityIndicator());
        }
        final products = mapStoreProducts(snapshot.data!);
        final filteredProducts = filterMapStoreProducts(products, _query);
        return CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  SasangSemanticSpacing.pageInset,
                  SasangSemanticSpacing.large,
                  SasangSemanticSpacing.pageInset,
                  SasangSemanticSpacing.medium,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('여행을 더 자세하게 기록하세요'),
                      style: SasangSemanticTypography.sheetTitle.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: SasangSemanticSpacing.close),
                    Text(
                      tr('국가 지도를 열면 도시와 지역 단위로 사진을 남길 수 있어요.'),
                      style: SasangSemanticTypography.supporting,
                    ),
                    const SizedBox(height: SasangSemanticSpacing.large),
                    // sasang-design-exception: Matches standard 46dp search control height across the app.
                    SizedBox(
                      height: 46,
                      child: CupertinoSearchTextField(
                        key: const ValueKey('map-store-search-field'),
                        placeholder: tr('국가 지도 검색'),
                        placeholderStyle: SasangSemanticTypography.body
                            .copyWith(
                              color:
                                  SasangSemanticColors.tertiaryTextAccessible,
                            ),
                        style: SasangSemanticTypography.body,
                        itemColor: SasangSemanticColors.tertiaryTextAccessible,
                        decoration: BoxDecoration(
                          color: SasangSemanticColors.surface,
                          borderRadius: SasangSemanticRadii.control,
                          border: Border.fromBorderSide(SasangBorders.subtle),
                        ),
                        onChanged: (value) => setState(() => _query = value),
                      ),
                    ),
                    const SizedBox(height: SasangSemanticSpacing.large),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          tr('국가별 지도'),
                          style: SasangSemanticTypography.sectionTitle,
                        ),
                        Text(
                          tr('${filteredProducts.length}개'),
                          key: const ValueKey('map-store-result-count'),
                          style: SasangSemanticTypography.caption,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (filteredProducts.isEmpty)
              SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    SasangSemanticSpacing.pageInset,
                    SasangSemanticSpacing.xxxLarge,
                    SasangSemanticSpacing.pageInset,
                    MediaQuery.paddingOf(context).bottom +
                        SasangSemanticSpacing.xxxLarge,
                  ),
                  child: Column(
                    children: [
                      Text(
                        tr('검색 결과가 없어요'),
                        key: const ValueKey('map-store-empty-search'),
                        style: SasangSemanticTypography.optionTitle,
                      ),
                      const SizedBox(height: SasangSemanticSpacing.small),
                      Text(
                        tr('다른 국가명이나 국가 코드를 입력해 보세요.'),
                        textAlign: TextAlign.center,
                        style: SasangSemanticTypography.supporting,
                      ),
                    ],
                  ),
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.only(
                  left: SasangSemanticSpacing.pageInset,
                  right: SasangSemanticSpacing.pageInset,
                  bottom:
                      MediaQuery.paddingOf(context).bottom +
                      SasangSemanticSpacing.xxxLarge,
                ),
                sliver: SliverGrid(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final product = filteredProducts[index];
                    return _ProductCard(
                      product: product,
                      onPressed: () => _showProduct(context, product),
                    );
                  }, childCount: filteredProducts.length),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: SasangSemanticSpacing.medium,
                    mainAxisSpacing: SasangSemanticSpacing.medium,
                    mainAxisExtent:
                        236 +
                        ((MediaQuery.textScalerOf(context).scale(1) - 1).clamp(
                              0,
                              2,
                            ) *
                            132),
                  ),
                ),
              ),
          ],
        );
      },
    ),
  );

  Future<void> _showProduct(
    BuildContext context,
    MapStoreProduct product,
  ) => showSasangSheet<void>(
    context,
    SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SasangSheetDragHandle(),
          const SizedBox(
            key: Key('map-store-modal-top-space'),
            height: SasangSemanticSpacing.medium,
          ),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tr('국가별 상세 지도'),
                      style: SasangSemanticTypography.caption.copyWith(
                        color: SasangSemanticColors.accentText,
                      ),
                    ),
                    const SizedBox(height: SasangSemanticSpacing.xSmall),
                    Text(
                      product.name,
                      style: SasangSemanticTypography.sheetTitle,
                    ),
                  ],
                ),
              ),
              SasangSheetCloseButton(onPressed: () => Navigator.pop(context)),
            ],
          ),
          const SizedBox(height: SasangSemanticSpacing.large),
          ClipRRect(
            borderRadius: SasangSemanticRadii.contentCard,
            // sasang-design-exception: Country preview container keeps fixed 150dp height inside detail sheet.
            child: SizedBox(
              height: 150,
              width: double.infinity,
              child: MapPreview(mode: MapMode.world, countryCode: product.code),
            ),
          ),
          const SizedBox(height: SasangSemanticSpacing.large),
          Text(
            product.description,
            style: SasangSemanticTypography.body.copyWith(
              color: SasangSemanticColors.textSecondary,
            ),
          ),
          const SizedBox(height: SasangSemanticSpacing.large),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                tr('지도 가격'),
                style: SasangSemanticTypography.supporting.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                product.priceLabel,
                style: SasangSemanticTypography.sectionTitle,
              ),
            ],
          ),
          const SizedBox(height: SasangSemanticSpacing.large),
          SasangPrimaryButton(onPressed: null, label: tr('출시 예정')),
        ],
      ),
    ),
  );
}

class _ProductCard extends StatelessWidget {
  const _ProductCard({required this.product, required this.onPressed});

  final MapStoreProduct product;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => CupertinoButton(
    padding: EdgeInsets.zero,
    borderRadius: SasangSemanticRadii.contentCard,
    onPressed: onPressed,
    child: Container(
      key: Key('map-store-product-${product.code}'),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: SasangSemanticColors.surface,
        borderRadius: SasangSemanticRadii.contentCard,
        border: Border.fromBorderSide(SasangBorders.subtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // sasang-design-exception: Fixed 104dp map preview height aligns cards across the 2-column grid.
          SizedBox(
            height: 104,
            width: double.infinity,
            child: MapPreview(mode: MapMode.world, countryCode: product.code),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(SasangSemanticSpacing.medium),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: SasangSemanticTypography.bodyStrong,
                  ),
                  const SizedBox(height: SasangSemanticSpacing.xSmall),
                  Text(
                    product.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: SasangSemanticTypography.caption.copyWith(
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          product.priceLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: SasangSemanticTypography.groupLabel,
                        ),
                      ),
                      const SizedBox(width: SasangSemanticSpacing.xSmall),
                      Flexible(
                        child: Align(
                          alignment: Alignment.centerRight,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: SasangSemanticSpacing.small,
                              vertical: SasangSemanticSpacing.optical,
                            ),
                            decoration: const BoxDecoration(
                              color: SasangSemanticColors.surfaceSubtle,
                              borderRadius: SasangSemanticRadii.pill,
                            ),
                            child: Text(
                              tr('출시 예정'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: SasangSemanticTypography.micro.copyWith(
                                color:
                                    SasangSemanticColors.tertiaryTextAccessible,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );
}
