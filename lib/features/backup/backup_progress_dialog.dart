import 'package:flutter/material.dart';

import '../../core/l10n/sasang_localizations.dart';
import '../../core/theme/sasang_theme.dart';
import '../../widgets/sasang_center_modal.dart';

class BackupProgressDialog extends StatelessWidget {
  const BackupProgressDialog({super.key});

  @override
  Widget build(BuildContext context) => SasangCenterModal(
    key: const Key('backup-progress-dialog'),
    cardKey: const Key('backup-progress-card'),
    semanticsLabel: tr('데이터 백업 진행'),
    child: Padding(
      padding: const EdgeInsets.fromLTRB(
        SasangSemanticSpacing.xLarge,
        SasangSemanticSpacing.xxLarge,
        SasangSemanticSpacing.xLarge,
        SasangSemanticSpacing.xxLarge,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SasangModalGraphic(kind: SasangModalGraphicKind.backup),
          const SizedBox(height: SasangSemanticSpacing.sheet),
          Text(
            tr('백업 파일을 만들고 있어요'),
            textAlign: TextAlign.center,
            style: SasangCenterModal.titleStyle,
          ),
          const SizedBox(height: SasangSemanticSpacing.small),
          Text(
            tr('여행 기록과 사진을 하나로 정리하는 중이에요.'),
            textAlign: TextAlign.center,
            style: SasangCenterModal.descriptionStyle,
          ),
          const SizedBox(height: SasangSemanticSpacing.xLarge),
          const SasangProgressBar(key: Key('backup-progress-indicator')),
        ],
      ),
    ),
  );
}
