import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../core/config/sasang_build_flags.dart';
import '../core/l10n/sasang_localizations.dart';
import '../core/theme/sasang_theme.dart';
import '../core/ads/sasang_ads.dart';

const adBannerReservedHeight = 58.0;

class AdBannerFrame extends StatelessWidget {
  const AdBannerFrame({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: adBannerReservedHeight,
    child: Center(child: child),
  );
}

enum AdPlacement { home, places, more }

String? adUnitIdFor({
  required AdPlacement placement,
  required TargetPlatform platform,
  required bool useTestAds,
}) {
  if (useTestAds) {
    return switch (platform) {
      TargetPlatform.android => 'ca-app-pub-3940256099942544/6300978111',
      TargetPlatform.iOS => 'ca-app-pub-3940256099942544/2934735716',
      _ => null,
    };
  }

  return switch ((platform, placement)) {
    (TargetPlatform.android, AdPlacement.home) =>
      'ca-app-pub-6638972080325593/8388425749',
    (TargetPlatform.android, AdPlacement.places) =>
      'ca-app-pub-6638972080325593/1709240829',
    (TargetPlatform.android, AdPlacement.more) =>
      'ca-app-pub-6638972080325593/5864108254',
    (TargetPlatform.iOS, AdPlacement.home) =>
      'ca-app-pub-6638972080325593/6737134392',
    (TargetPlatform.iOS, AdPlacement.places) =>
      'ca-app-pub-6638972080325593/8050216064',
    (TargetPlatform.iOS, AdPlacement.more) =>
      'ca-app-pub-6638972080325593/2115363102',
    _ => null,
  };
}

class AdBanner extends StatefulWidget {
  const AdBanner({required this.placement, super.key});
  final AdPlacement placement;

  @override
  State<AdBanner> createState() => _AdBannerState();
}

class _AdBannerState extends State<AdBanner> {
  BannerAd? _ad;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    unawaited(_loadAd());
  }

  Future<void> _loadAd() async {
    final adsReady = await sasangAds.ready;
    if (!adsReady || !mounted) return;
    final adUnitId = adUnitIdFor(
      placement: widget.placement,
      platform: defaultTargetPlatform,
      useTestAds: kDebugMode,
    );
    if (adUnitId == null) return;
    final ad = BannerAd(
      size: AdSize.banner,
      adUnitId: adUnitId,
      request: const AdRequest(nonPersonalizedAds: true),
      listener: BannerAdListener(
        onAdLoaded: (_) {
          if (mounted) setState(() => _loaded = true);
        },
        onAdFailedToLoad: (ad, _) => ad.dispose(),
      ),
    );
    _ad = ad;
    await ad.load();
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (kSasangStoreCapture) return const SizedBox.shrink();
    final ad = _ad;
    if (!_loaded || ad == null) {
      return AdBannerFrame(
        child: Container(
          height: adBannerReservedHeight,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: SasangSemanticColors.surface,
            borderRadius: SasangSemanticRadii.compact,
            border: Border.fromBorderSide(SasangBorders.subtle),
          ),
          child: Text(
            tr('광고'),
            style: SasangSemanticTypography.caption.copyWith(
              color: SasangSemanticColors.textTertiary,
            ),
          ),
        ),
      );
    }
    return AdBannerFrame(
      child: SizedBox(
        width: ad.size.width.toDouble(),
        height: ad.size.height.toDouble(),
        child: AdWidget(ad: ad),
      ),
    );
  }
}
