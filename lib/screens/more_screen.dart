import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../core/l10n/sasang_localizations.dart';
import '../core/theme/sasang_theme.dart';
import '../features/backup/backup_progress_dialog.dart';
import '../features/backup/sasang_backup_service.dart';
import '../features/more/info_content.dart';
import '../features/state/sasang_state.dart';
import '../widgets/ad_banner.dart';
import '../widgets/sasang_center_modal.dart';

class MoreScreen extends StatefulWidget {
  const MoreScreen({required this.state, super.key, this.backupService});
  final SasangState state;
  final SasangBackupService? backupService;

  @override
  State<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends State<MoreScreen> {
  late final SasangBackupService _backupService =
      widget.backupService ??
      SasangBackupService(storage: widget.state.storage);
  bool _backupInProgress = false;

  Future<void> _backup() async {
    final approved = await showSasangCenterConfirmDialog(
      context,
      title: tr('데이터 백업하기'),
      message: tr(
        '여행 기록과 원본 사진을 하나의 파일로 만듭니다. 백업 파일은 암호화되지 않으므로 안전한 곳에 보관해 주세요.',
      ),
      action: tr('백업 파일 만들기'),
      graphic: SasangModalGraphicKind.backup,
    );
    if (!approved || !mounted) return;
    setState(() => _backupInProgress = true);
    try {
      final result = await _backupService.create(
        name: widget.state.name,
        profileImageUri: widget.state.profileImageUri,
        albums: widget.state.regionPhotoAlbums,
      );
      if (!mounted) return;
      setState(() => _backupInProgress = false);
      final renderBox = context.findRenderObject() as RenderBox?;
      final origin = renderBox == null
          ? Rect.fromLTWH(0, 0, MediaQuery.sizeOf(context).width, 1)
          : renderBox.localToGlobal(Offset.zero) & renderBox.size;
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(result.file.path, mimeType: 'application/zip')],
          title: tr('사상 데이터 백업'),
          sharePositionOrigin: origin,
        ),
      );
    } on SasangBackupException catch (error) {
      if (mounted) await _showBackupError(error.message);
    } on Object {
      if (mounted) {
        await _showBackupError(tr('백업 파일을 만들지 못했어요. 잠시 후 다시 시도해 주세요.'));
      }
    } finally {
      if (mounted) setState(() => _backupInProgress = false);
    }
  }

  Future<void> _showBackupError(String message) => showCupertinoDialog<void>(
    context: context,
    builder: (context) => CupertinoAlertDialog(
      title: Text(tr('백업 실패')),
      content: Padding(
        padding: const EdgeInsets.only(top: SasangSemanticSpacing.small),
        child: Text(message),
      ),
      actions: [
        CupertinoDialogAction(
          onPressed: () => Navigator.pop(context),
          child: Text(tr('확인')),
        ),
      ],
    ),
  );

  Future<void> _logout() async {
    final approved = await _confirm(
      tr('로그아웃'),
      tr('기기에 저장된 여행 기록과 프로필은 유지됩니다.'),
      tr('로그아웃'),
      graphic: SasangModalGraphicKind.logout,
    );
    if (!approved || !mounted) return;
    widget.state.logout();
    Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false);
  }

  Future<void> _clear() async {
    final approved = await _confirm(
      tr('데이터 지우고 로그아웃'),
      tr('기기에 저장된 모든 여행 기록과 프로필 정보를 초기화합니다.'),
      tr('데이터 지우기'),
      destructive: true,
      graphic: SasangModalGraphicKind.delete,
    );
    if (!approved || !mounted) return;
    await widget.state.clearAllData();
    if (mounted) {
      Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false);
    }
  }

  Future<bool> _confirm(
    String title,
    String body,
    String action, {
    bool destructive = false,
    SasangModalGraphicKind? graphic,
  }) => showSasangCenterConfirmDialog(
    context,
    title: title,
    message: body,
    action: action,
    destructive: destructive,
    graphic: graphic,
  );

  Future<void> _chooseLanguage() async {
    final selected = await showCupertinoModalPopup<SasangLanguage>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: Text(tr('언어 선택')),
        actions: [
          for (final language in SasangLanguage.values)
            CupertinoActionSheetAction(
              onPressed: () => Navigator.pop(context, language),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(language.displayName),
                  if (widget.state.language == language) ...[
                    const SizedBox(width: SasangSemanticSpacing.small),
                    const Icon(
                      CupertinoIcons.check_mark,
                      size: 18,
                      color: SasangSemanticColors.accent,
                    ),
                  ],
                ],
              ),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
          onPressed: () => Navigator.pop(context),
          child: Text(tr('취소')),
        ),
      ),
    );
    if (selected != null) widget.state.setLanguage(selected);
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      ColoredBox(
        color: SasangSemanticColors.canvasSubtle,
        child: SafeArea(
          child: ListView(
            key: const ValueKey('more-scroll-view'),
            // sasang-design-exception: Bottom inset clears the 66dp floating bottom navigation bar.
            padding: const EdgeInsets.only(
              top: SasangSemanticSpacing.sheet,
              bottom: 120,
            ),
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SasangSemanticSpacing.pageInset,
                ),
                child: Text(
                  tr('더보기'),
                  key: const ValueKey('more-page-title'),
                  style: SasangSemanticTypography.pageTitle,
                ),
              ),
              const SizedBox(height: SasangSemanticSpacing.sheet),
              const _MoreAdArea(),
              const SizedBox(height: SasangSemanticSpacing.xLarge),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SasangSemanticSpacing.pageInset,
                ),
                child: _section('settings', tr('설정'), [
                  _MoreMenuItem(
                    label: tr('언어'),
                    trailingValue: widget.state.language.displayName,
                    keyId: '${tr('언어')} · ${widget.state.language.displayName}',
                    onTap: _chooseLanguage,
                  ),
                ]),
              ),
              const SizedBox(height: SasangSemanticSpacing.xLarge),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SasangSemanticSpacing.pageInset,
                ),
                child: _section('map', tr('지도'), [
                  _MoreMenuItem(
                    label: tr('지도 상점'),
                    onTap: () => Navigator.pushNamed(context, '/map-store'),
                  ),
                ]),
              ),
              const SizedBox(height: SasangSemanticSpacing.xLarge),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SasangSemanticSpacing.pageInset,
                ),
                child: _section('information', tr('약관 및 정보'), [
                  for (final item in InfoContent.items)
                    _MoreMenuItem(
                      label: item.label,
                      onTap: () =>
                          Navigator.pushNamed(context, '/info/${item.id}'),
                    ),
                ]),
              ),
              const SizedBox(height: SasangSemanticSpacing.xLarge),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: SasangSemanticSpacing.pageInset,
                ),
                child: _section('account', tr('계정 및 데이터'), [
                  _MoreMenuItem(
                    label: _backupInProgress
                        ? tr('백업 파일 만드는 중…')
                        : tr('데이터 백업하기'),
                    onTap: _backupInProgress ? null : _backup,
                    showsChevron: false,
                  ),
                  _MoreMenuItem(
                    label: tr('로그아웃'),
                    onTap: _logout,
                    showsChevron: false,
                  ),
                  _MoreMenuItem(
                    label: tr('데이터 지우고 로그아웃하기'),
                    onTap: _clear,
                    showsChevron: false,
                    destructive: true,
                  ),
                ]),
              ),
            ],
          ),
        ),
      ),
      if (_backupInProgress)
        const Positioned.fill(child: BackupProgressDialog()),
    ],
  );

  Widget _section(String id, String title, List<_MoreMenuItem> items) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Padding(
        padding: const EdgeInsets.only(left: SasangSemanticSpacing.xSmall),
        child: Text(
          title,
          style: SasangSemanticTypography.groupLabel.copyWith(
            color: SasangSemanticColors.textSecondary,
          ),
        ),
      ),
      const SizedBox(height: SasangSemanticSpacing.small),
      Container(
        key: ValueKey('more-section-card-$id'),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: SasangSemanticColors.surface,
          borderRadius: SasangSemanticRadii.settingsGroup,
          border: Border.fromBorderSide(SasangBorders.subtle),
        ),
        child: Column(
          children: [
            for (var index = 0; index < items.length; index++) ...[
              _MoreMenuRow(item: items[index]),
              if (index != items.length - 1)
                const Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: SasangSemanticSpacing.large,
                  ),
                  child: Divider(
                    height: 1,
                    thickness: SasangBorders.hairlineWidth,
                    color: SasangSemanticColors.borderSubtle,
                  ),
                ),
            ],
          ],
        ),
      ),
    ],
  );
}

class _MoreAdArea extends StatelessWidget {
  const _MoreAdArea();

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(
      horizontal: SasangSemanticSpacing.pageInset,
    ),
    child: SizedBox(
      key: const ValueKey('more-ad-area'),
      height: adBannerReservedHeight,
      width: double.infinity,
      child: const Center(child: AdBanner(placement: AdPlacement.more)),
    ),
  );
}

class _MoreMenuItem {
  const _MoreMenuItem({
    required this.label,
    required this.onTap,
    this.trailingValue,
    this.keyId,
    this.showsChevron = true,
    this.destructive = false,
  });

  final String label;
  final String? trailingValue;
  final String? keyId;
  final VoidCallback? onTap;
  final bool showsChevron;
  final bool destructive;
}

class _MoreMenuRow extends StatelessWidget {
  const _MoreMenuRow({required this.item});

  final _MoreMenuItem item;

  @override
  Widget build(BuildContext context) {
    final foregroundColor = item.destructive
        ? SasangSemanticColors.destructiveText
        : SasangSemanticColors.textPrimary;

    return CupertinoButton(
      key: ValueKey('more-menu-${item.keyId ?? item.label}'),
      padding: EdgeInsets.zero,
      minimumSize: Size.zero,
      pressedOpacity: item.destructive
          ? SasangComponentStates.pressedDestructiveOpacity
          : SasangComponentStates.pressedContentOpacity,
      onPressed: item.onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 54),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: SasangSemanticSpacing.large,
            vertical: SasangSemanticSpacing.medium,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  item.label,
                  style: SasangSemanticTypography.bodyStrong.copyWith(
                    color: foregroundColor,
                  ),
                ),
              ),
              if (item.trailingValue != null) ...[
                const SizedBox(width: SasangSemanticSpacing.small),
                Text(
                  item.trailingValue!,
                  style: SasangSemanticTypography.supporting.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
              if (item.showsChevron) ...[
                const SizedBox(width: SasangSemanticSpacing.small),
                const Icon(
                  CupertinoIcons.chevron_forward,
                  size: 16,
                  color: SasangSemanticColors.textTertiary,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
