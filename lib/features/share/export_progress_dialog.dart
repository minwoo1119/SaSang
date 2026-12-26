import 'package:flutter/material.dart';

import '../../core/l10n/sasang_localizations.dart';
import '../../core/theme/sasang_theme.dart';
import '../../widgets/sasang_center_modal.dart';
import 'map_share_service.dart';

class ExportProgressDialog extends StatelessWidget {
  const ExportProgressDialog({
    required this.progress,
    required this.format,
    this.onCancel,
    this.onRetry,
    this.onClose,
    super.key,
  });

  final MapExportProgress progress;
  final MapShareFormat format;
  final VoidCallback? onCancel;
  final VoidCallback? onRetry;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final state = _contentFor(progress.phase, format);
    final fraction = progress.phase == MapExportPhase.rendering
        ? progress.fraction?.clamp(0, 1).toDouble()
        : null;
    final terminal =
        progress.phase == MapExportPhase.failed ||
        progress.phase == MapExportPhase.cancelled;
    final isFailed = progress.phase == MapExportPhase.failed;

    return SasangCenterModal(
      key: const Key('share-export-progress-dialog'),
      cardKey: const Key('share-export-progress-card'),
      semanticsLabel: tr('내보내기 진행'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          SasangSemanticSpacing.xLarge,
          SasangSemanticSpacing.xxLarge,
          SasangSemanticSpacing.xLarge,
          SasangSemanticSpacing.xLarge,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!terminal) ...[
              const SasangModalGraphic(kind: SasangModalGraphicKind.exporting),
              const SizedBox(height: SasangSemanticSpacing.sheet),
            ] else if (isFailed) ...[
              const SasangModalGraphic(kind: SasangModalGraphicKind.warning),
              const SizedBox(height: SasangSemanticSpacing.sheet),
            ],
            Text(
              state.title,
              key: const Key('share-export-progress-title'),
              textAlign: TextAlign.center,
              style: SasangCenterModal.titleStyle,
            ),
            const SizedBox(height: SasangSemanticSpacing.small),
            Text(
              state.description,
              key: const Key('share-export-progress-description'),
              textAlign: TextAlign.center,
              style: SasangCenterModal.descriptionStyle,
            ),
            if (!terminal) ...[
              const SizedBox(height: SasangSemanticSpacing.xLarge),
              SasangProgressBar(
                key: const Key('share-video-progress'),
                value: fraction,
                percentKey: const Key('share-video-progress-percent'),
              ),
              if (onCancel != null) ...[
                const SizedBox(height: SasangSemanticSpacing.sheet),
                SizedBox(
                  width: double.infinity,
                  child: SasangModalQuietButton(
                    key: const Key('share-export-cancel'),
                    label: tr('내보내기 취소'),
                    onPressed: onCancel!,
                  ),
                ),
              ],
            ] else if (onRetry != null && onClose != null) ...[
              const SizedBox(height: SasangSemanticSpacing.xLarge),
              SasangModalButtonRow(
                secondary: SasangModalActionButton(
                  label: tr('닫기'),
                  onPressed: onClose!,
                ),
                primary: SasangModalActionButton(
                  key: const Key('share-export-retry'),
                  label: tr('다시 시도'),
                  emphasized: true,
                  onPressed: onRetry!,
                ),
              ),
            ] else if (onClose != null) ...[
              const SizedBox(height: SasangSemanticSpacing.xLarge),
              SizedBox(
                width: double.infinity,
                child: SasangModalActionButton(
                  label: tr('닫기'),
                  emphasized: true,
                  onPressed: onClose!,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

({String title, String description}) _contentFor(
  MapExportPhase phase,
  MapShareFormat format,
) {
  final video = format == MapShareFormat.video;
  return switch (phase) {
    MapExportPhase.preparing => (
      title: video ? tr('여행 영상을 만들고 있어요') : tr('여행 지도를 만들고 있어요'),
      description: tr('사진을 정리하는 중이에요.'),
    ),
    MapExportPhase.rendering => (
      title: video ? tr('여행 영상을 만들고 있어요') : tr('여행 지도를 만들고 있어요'),
      description: video
          ? tr('여행의 순간을 영상으로 담고 있어요.')
          : tr('여행의 순간을 한 장에 담고 있어요.'),
    ),
    MapExportPhase.encoding => (
      title: tr('거의 다 됐어요'),
      description: video ? tr('완성된 영상을 저장하고 있어요.') : tr('완성된 사진을 저장하고 있어요.'),
    ),
    MapExportPhase.ready => (
      title: video ? tr('영상이 준비됐어요') : tr('사진이 준비됐어요'),
      description: tr('공유 화면을 여는 중이에요.'),
    ),
    MapExportPhase.cancelled => (
      title: tr('내보내기를 중단했어요'),
      description: tr('지도와 여행 기록은 그대로 유지돼요.'),
    ),
    MapExportPhase.failed => (
      title: video ? tr('영상을 만들지 못했어요') : tr('사진을 만들지 못했어요'),
      description: tr('기기 저장 공간을 확인한 뒤 다시 시도해 주세요.'),
    ),
  };
}
