import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../core/l10n/sasang_localizations.dart';

import '../core/theme/sasang_theme.dart';

class SasangSurface extends StatelessWidget {
  const SasangSurface({
    required this.child,
    super.key,
    this.padding,
    this.radius = 18,
    this.blur = false,
    this.color,
  });

  final Widget child;
  final EdgeInsetsGeometry? padding;
  final double radius;
  final bool blur;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final content = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? Colors.white.withValues(alpha: blur ? 0.94 : 1),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: blur ? SasangOverlayStyle.border : SasangColors.divider,
          width: 0.6,
        ),
      ),
      child: child,
    );
    if (!blur) {
      return Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0F18181B),
              blurRadius: 20,
              offset: Offset(0, 7),
            ),
          ],
        ),
        child: content,
      );
    }
    return DecoratedBox(
      key: const Key('sasang-blur-shadow'),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: SasangOverlayStyle.shadows,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
          child: content,
        ),
      ),
    );
  }
}

class SasangSheetDragHandle extends StatelessWidget {
  const SasangSheetDragHandle({super.key});

  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      // sasang-design-exception: Bottom sheet drag handle optical dimensions are fixed 36x4dp.
      width: 36,
      height: 4,
      decoration: const BoxDecoration(
        color: SasangSemanticColors.disabledSurface,
        borderRadius: SasangSemanticRadii.pill,
      ),
    ),
  );
}

class SasangSheetCloseButton extends StatelessWidget {
  const SasangSheetCloseButton({
    required this.onPressed,
    super.key,
    this.buttonKey,
  });

  final VoidCallback onPressed;
  final Key? buttonKey;

  @override
  Widget build(BuildContext context) => Semantics(
    label: tr('닫기'),
    button: true,
    child: CupertinoButton(
      key: buttonKey,
      padding: EdgeInsets.zero,
      minimumSize: const Size(
        SasangComponentStates.minimumTargetSize,
        SasangComponentStates.minimumTargetSize,
      ),
      onPressed: onPressed,
      child: Container(
        // sasang-design-exception: Compact 36dp circular visual inside 44dp accessible hit target.
        width: 36,
        height: 36,
        decoration: const BoxDecoration(
          color: SasangSemanticColors.surfaceSubtle,
          shape: BoxShape.circle,
        ),
        child: const Icon(
          CupertinoIcons.xmark,
          size: 15,
          color: SasangSemanticColors.textSecondary,
        ),
      ),
    ),
  );
}

class SasangPrimaryButton extends StatelessWidget {
  const SasangPrimaryButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.icon,
    this.height = 52,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final double height;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final foreground = enabled
        ? SasangSemanticColors.surface
        : SasangSemanticColors.tertiaryTextAccessible;
    final textStyle = SasangSemanticTypography.button.copyWith(
      color: foreground,
    );
    return SizedBox(
      width: double.infinity,
      height: height,
      child: CupertinoButton(
        padding: const EdgeInsets.symmetric(
          horizontal: SasangSemanticSpacing.large,
        ),
        borderRadius: SasangSemanticRadii.control,
        color: SasangSemanticColors.accent,
        disabledColor: SasangSemanticColors.disabledSurface,
        onPressed: onPressed,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, color: foreground, size: 20),
              const SizedBox(width: SasangSemanticSpacing.small),
            ],
            if (MediaQuery.textScalerOf(context).scale(1) >= 1.5)
              Flexible(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: textStyle,
                ),
              )
            else
              Text(label, style: textStyle),
          ],
        ),
      ),
    );
  }
}

class SasangTextButton extends StatelessWidget {
  const SasangTextButton({
    required this.label,
    required this.onPressed,
    super.key,
    this.destructive = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool destructive;

  @override
  Widget build(BuildContext context) => CupertinoButton(
    padding: const EdgeInsets.symmetric(
      horizontal: SasangSemanticSpacing.medium,
      vertical: SasangSemanticSpacing.small,
    ),
    onPressed: onPressed,
    child: Text(
      label,
      style: SasangSemanticTypography.button.copyWith(
        color: destructive
            ? SasangSemanticColors.destructiveText
            : SasangSemanticColors.accentText,
      ),
    ),
  );
}

class SasangChevronRow extends StatelessWidget {
  const SasangChevronRow({required this.label, required this.onTap, super.key});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => CupertinoButton(
    padding: const EdgeInsets.symmetric(horizontal: 16),
    onPressed: onTap,
    child: SizedBox(
      height: 52,
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                color: SasangColors.ink,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const Icon(
            CupertinoIcons.chevron_forward,
            size: 18,
            color: SasangColors.secondary,
          ),
        ],
      ),
    ),
  );
}

Future<bool> showSasangConfirmDialog(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
  bool destructive = false,
}) async =>
    await showCupertinoDialog<bool>(
      context: context,
      builder: (context) => CupertinoAlertDialog(
        title: Text(title),
        content: Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Text(message),
        ),
        actions: [
          CupertinoDialogAction(
            onPressed: () => Navigator.pop(context, false),
            child: Text(tr('취소')),
          ),
          CupertinoDialogAction(
            isDestructiveAction: destructive,
            isDefaultAction: !destructive,
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

Future<T?> showSasangSheet<T>(BuildContext context, Widget child) =>
    showModalBottomSheet<T>(
      context: context,
      backgroundColor: Colors.transparent,
      barrierColor: SasangSemanticColors.sheetScrim,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        top: false,
        child: Container(
          margin: const EdgeInsets.only(
            left: SasangSemanticSpacing.small,
            right: SasangSemanticSpacing.small,
            bottom: SasangSemanticSpacing.small,
          ),
          padding: const EdgeInsets.fromLTRB(
            SasangSemanticSpacing.sheet,
            SasangSemanticSpacing.medium,
            SasangSemanticSpacing.sheet,
            SasangSemanticSpacing.sheet,
          ),
          decoration: const BoxDecoration(
            color: SasangSemanticColors.surface,
            borderRadius: SasangSemanticRadii.sheet,
          ),
          child: child,
        ),
      ),
    );
