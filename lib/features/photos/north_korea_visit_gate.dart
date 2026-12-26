import '../../core/l10n/sasang_localizations.dart';
import '../../models/map_models.dart';

const northKoreaRegionCode = 'KP';

class NorthKoreaVisitGate {
  static const requiredConfirmations = 3;

  int _confirmedCount = 0;

  int get confirmedCount => _confirmedCount;
  bool get isUnlocked => _confirmedCount >= requiredConfirmations;

  bool requiresConfirmation(MapMode mode, String regionCode) =>
      mode == MapMode.world &&
      regionCode == northKoreaRegionCode &&
      !isUnlocked;

  bool registerDecision(bool confirmed) {
    if (!confirmed) return false;
    if (!isUnlocked) _confirmedCount += 1;
    return isUnlocked;
  }
}

String northKoreaConfirmationTitle(int attempt) => switch (attempt) {
  1 => tr('잠깐만요, 북한이요?'),
  2 => tr('아니, 진짜로요?'),
  _ => tr('거짓말 아니시죠?'),
};

String northKoreaConfirmationMessage(int attempt) => switch (attempt) {
  1 => tr('진짜로 북한에 다녀오신 건가요?'),
  2 => tr('혹시 지도에서 잘못 누르신 건 아니죠?'),
  _ => tr('알겠습니다… 믿어드릴게요. 사진 골라주세요!'),
};

String northKoreaConfirmationAction(int attempt) => switch (attempt) {
  1 => tr('네, 다녀왔어요'),
  2 => tr('진짜 다녀왔어요'),
  _ => tr('사진 고르기'),
};
