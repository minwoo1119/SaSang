import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../core/l10n/sasang_localizations.dart';
import '../core/theme/sasang_theme.dart';
import '../features/more/info_content.dart';

class InfoDetailScreen extends StatefulWidget {
  const InfoDetailScreen({required this.content, super.key, this.packageInfo});

  final InfoContent content;
  final Future<PackageInfo>? packageInfo;

  @override
  State<InfoDetailScreen> createState() => _InfoDetailScreenState();
}

class _InfoDetailScreenState extends State<InfoDetailScreen> {
  late final Future<PackageInfo> _packageInfo =
      widget.packageInfo ?? PackageInfo.fromPlatform();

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
        widget.content.title,
        style: SasangSemanticTypography.navigationTitle,
      ),
    ),
    body: widget.content.isAppInfo
        ? _AppInfoBody(content: widget.content, packageInfo: _packageInfo)
        : _DocumentBody(content: widget.content),
  );
}

class _DocumentBody extends StatelessWidget {
  const _DocumentBody({required this.content});

  final InfoContent content;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    key: ValueKey('info-document-${content.id}'),
    padding: EdgeInsets.fromLTRB(
      SasangSemanticSpacing.documentInset,
      SasangSemanticSpacing.xxLarge,
      SasangSemanticSpacing.documentInset,
      MediaQuery.paddingOf(context).bottom + SasangSemanticSpacing.xxxLarge,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(content.title, style: SasangSemanticTypography.pageTitle),
        const SizedBox(height: SasangSemanticSpacing.small),
        Text(
          content.effectiveDate == null
              ? tr('시행일 미정')
              : tr('시행일 ${content.effectiveDate}'),
          key: ValueKey('info-effective-date-${content.id}'),
          style: SasangSemanticTypography.supporting.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: SasangSemanticSpacing.xxLarge),
        for (var index = 0; index < content.sections.length; index++) ...[
          _DocumentSection(section: content.sections[index]),
          if (index != content.sections.length - 1)
            const SizedBox(height: SasangSemanticSpacing.xxLarge),
        ],
      ],
    ),
  );
}

class _DocumentSection extends StatelessWidget {
  const _DocumentSection({required this.section});

  final InfoSection section;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(section.title, style: SasangSemanticTypography.sectionTitle),
      const SizedBox(height: SasangSemanticSpacing.medium),
      for (var index = 0; index < section.paragraphs.length; index++) ...[
        Text(
          section.paragraphs[index],
          style: SasangSemanticTypography.legalBody,
        ),
        if (index != section.paragraphs.length - 1)
          const SizedBox(height: SasangSemanticSpacing.medium),
      ],
    ],
  );
}

class _AppInfoBody extends StatelessWidget {
  const _AppInfoBody({required this.content, required this.packageInfo});

  final InfoContent content;
  final Future<PackageInfo> packageInfo;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    key: const ValueKey('app-info-scroll-view'),
    padding: EdgeInsets.fromLTRB(
      SasangSemanticSpacing.documentInset,
      SasangSemanticSpacing.xxLarge,
      SasangSemanticSpacing.documentInset,
      MediaQuery.paddingOf(context).bottom + SasangSemanticSpacing.xxxLarge,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Column(
            children: [
              ClipRRect(
                borderRadius: SasangSemanticRadii.contentCard,
                child: Image.asset(
                  'assets/images/icon.png',
                  key: const ValueKey('app-info-icon'),
                  width: 84,
                  height: 84,
                  fit: BoxFit.cover,
                  semanticLabel: tr('사상 앱 아이콘'),
                ),
              ),
              const SizedBox(height: SasangSemanticSpacing.large),
              Text(tr('사상'), style: SasangSemanticTypography.pageTitle),
              const SizedBox(height: SasangSemanticSpacing.close),
              Text(
                tr('나의 여행을 지도에 남기다'),
                textAlign: TextAlign.center,
                style: SasangSemanticTypography.body.copyWith(
                  color: SasangSemanticColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: SasangSemanticSpacing.xxLarge),
        for (final section in content.sections) ...[
          Text(section.title, style: SasangSemanticTypography.sectionTitle),
          const SizedBox(height: SasangSemanticSpacing.medium),
          for (final paragraph in section.paragraphs)
            Padding(
              padding: const EdgeInsets.only(
                bottom: SasangSemanticSpacing.medium,
              ),
              child: Text(
                paragraph,
                style: SasangSemanticTypography.body.copyWith(
                  color: SasangSemanticColors.textSecondary,
                ),
              ),
            ),
        ],
        const SizedBox(height: SasangSemanticSpacing.xLarge),
        Text(tr('상세 정보'), style: SasangSemanticTypography.sectionTitle),
        const SizedBox(height: SasangSemanticSpacing.medium),
        Container(
          key: const ValueKey('app-info-detail-group'),
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: SasangSemanticColors.surface,
            borderRadius: SasangSemanticRadii.settingsGroup,
            border: Border.fromBorderSide(SasangBorders.subtle),
          ),
          child: Column(
            children: [
              _VersionRow(packageInfo: packageInfo),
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
              _LicenseRow(packageInfo: packageInfo),
            ],
          ),
        ),
      ],
    ),
  );
}

class _VersionRow extends StatelessWidget {
  const _VersionRow({required this.packageInfo});

  final Future<PackageInfo> packageInfo;

  @override
  Widget build(BuildContext context) => _InfoRow(
    label: tr('버전'),
    trailing: FutureBuilder<PackageInfo>(
      future: packageInfo,
      builder: (context, snapshot) {
        final info = snapshot.data;
        final label = info == null
            ? tr('확인 중')
            : '${info.version} (${info.buildNumber})';
        return Text(
          label,
          key: const ValueKey('app-version-label'),
          style: SasangSemanticTypography.supporting.copyWith(
            fontWeight: FontWeight.w600,
          ),
        );
      },
    ),
  );
}

class _LicenseRow extends StatelessWidget {
  const _LicenseRow({required this.packageInfo});

  final Future<PackageInfo> packageInfo;

  @override
  Widget build(BuildContext context) => CupertinoButton(
    key: const ValueKey('open-source-licenses-button'),
    padding: EdgeInsets.zero,
    onPressed: () async {
      final info = await packageInfo;
      if (!context.mounted) return;
      showLicensePage(
        context: context,
        applicationName: tr('사상'),
        applicationVersion: '${info.version} (${info.buildNumber})',
        applicationIcon: Padding(
          padding: const EdgeInsets.all(SasangSemanticSpacing.small),
          child: Image.asset('assets/images/icon.png', width: 56, height: 56),
        ),
      );
    },
    child: _InfoRow(
      label: tr('오픈소스 라이선스'),
      trailing: const Icon(
        CupertinoIcons.chevron_forward,
        size: 16,
        color: SasangSemanticColors.textTertiary,
      ),
    ),
  );
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.trailing});

  final String label;
  final Widget trailing;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: 56),
    child: Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: SasangSemanticSpacing.large,
        vertical: SasangSemanticSpacing.medium,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: SasangSemanticTypography.bodyStrong),
          ),
          const SizedBox(width: SasangSemanticSpacing.large),
          Flexible(child: trailing),
        ],
      ),
    ),
  );
}
