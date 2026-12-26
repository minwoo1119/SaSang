import 'package:flutter/material.dart';

import '../core/l10n/sasang_localizations.dart';
import '../core/theme/sasang_theme.dart';
import '../features/state/sasang_state.dart';
import '../widgets/sasang_ui.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({required this.state, super.key});

  final SasangState state;

  void _start(BuildContext context) {
    state.start();
    Navigator.pushReplacementNamed(context, '/home');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(SasangSemanticSpacing.xLarge),
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(
                        SasangSemanticSpacing.small,
                      ),
                      decoration: BoxDecoration(
                        color: SasangSemanticColors.surface,
                        borderRadius: SasangSemanticRadii.sheet,
                        border: Border.fromBorderSide(SasangBorders.subtle),
                        boxShadow: SasangElevation.low,
                      ),
                      child: ClipRRect(
                        borderRadius: SasangSemanticRadii.contentCard,
                        child: Image.asset(
                          'assets/images/icon.png',
                          width: 76,
                          height: 76,
                        ),
                      ),
                    ),
                    const SizedBox(height: SasangSemanticSpacing.xLarge),
                    Image.asset(
                      'assets/images/main-text-design.png',
                      width: 140,
                      height: 86,
                      fit: BoxFit.contain,
                    ),
                    Text(
                      tr('사진으로 채우는 여행 지도'),
                      style: SasangSemanticTypography.sectionTitle,
                    ),
                    const SizedBox(height: SasangSemanticSpacing.small),
                    Text(
                      tr('방문한 지역을 고르고, 그 경계 안에 내 사진을 담아보세요.'),
                      textAlign: TextAlign.center,
                      style: SasangSemanticTypography.body.copyWith(
                        color: SasangSemanticColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SasangPrimaryButton(
              label: tr('시작하기'),
              height: 56,
              onPressed: () => _start(context),
            ),
          ],
        ),
      ),
    ),
  );
}
