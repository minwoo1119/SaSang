# Sasang 전체 스크린샷 기반 UI 완성도 감사 및 개선 계획

- 작성일: 2026-12-26
- 기준 브랜치: `dev` (`5320a61`, v1.1.3) -> 이슈 브랜치 `feat/31-ui-visual-polish` (#31)
- 참고 자료:
  - 전체 앱 캡처 51장 + 내보내기 영상 2건 (`screenshots/01~53`)
  - 공식 디자인 기준 (`docs/design/02-design-principles.md`, `03-design-tokens-proposal.md`, `09-common-components.md`, `10-screen-exceptions.md`)
  - 참고: 기존 `06-token-foundation.md`가 이미 존재하므로 본 문서는 공식 번호 체계에 따라 `13-visual-polish-audit.md`로 기록합니다.

## 1. 감사 원칙 및 보존 구조

본 개선은 Sasang을 다른 앱처럼 전면 리디자인하지 않고, 현재 화이트·블루 사진 중심 정체성을 유지한 채 화면별 시각적 잡음·불일치·대비 부족을 정리합니다.

### 반드시 유지하는 구조
- Full-screen Map 및 지도 위 Floating Overlay(통계, 공유, 지도 선택, 검색, 확대/축소/1:1, 선택 지역 컨트롤)
- 3탭 Floating Bottom Navigation (`지도`, `장소`, `더보기`)
- 내 지도 2열 미리보기 카드 및 sticky 상점 footer
- 사진/영상 내보내기 커스텀 Bottom Sheet(9:16 미리보기 2행)
- Toss 스타일 중앙 Export/Backup Progress Dialog
- 지역 사진 캐러셀 및 대표 사진/날짜/삭제 기능
- 장소 사진 카드 `radius.media` 8dp 예외, 검색 `radius.pill` 예외, Flutter 표준 `LicensePage`
- 기존 저장, 폴리곤 사진 클리핑, 공유·내보내기, 백업 로직

### 온보딩 PR 병합 상태 확인 (`01~06`)
- `dev` (`5320a61`)에 온보딩 5단계 및 다국어 시작 화면(`1a1dd23`, PR #28)이 이미 병합되어 있으며, `lib/screens/onboarding_screen.dart`와 `lib/screens/login_screen.dart`가 현재 프로덕션 기준입니다.

---

## 2. 화면별 상세 감사 및 개선 계획

### 영역 1. 지역 사진 앨범 — 빈 상태 및 캐러셀 장식 (`18~20`)
- **관련 스크린샷**: `18_region_album_sheet_empty.png`, `19_region_album_sheet_photos.png`, `20_region_album_sheet_non_cover.png`
- **실제 파일 및 위젯**: `lib/features/photos/region_photo_album_sheet.dart` (`RegionPhotoAlbumSheet`, `_AlbumPhotoCard`, `_AddPhotoCard`)
- **현재 문제**:
  1. 사진이 0장인 빈 상태(`18`)에서도 310dp 높이 `PageView`와 44dp 빈 하단 공간이 그대로 렌더링되어 시트가 과도하게 크고 텅 비어 보임.
  2. 보유 사진 캐러셀(`19~20`)에 정지 기울기(`restingAngle`), 5dp 흰 폴라로이드 프레임, 강한 그림자(`#2218181B blur 24 y 10`)가 동시에 겹쳐 사진보다 장식이 앞서고, 가로 사진(`20`) 상하에 과도한 여백과 인접 카드 절단이 발생함.
  3. 닫기 버튼·드래그 핸들·액션 텍스트(`삭제`, `대표 사진으로`)가 raw 값과 낮은 대비 색상을 사용함.
- **유지할 요소**: 보유 사진의 가로 스와이프 캐러셀, 가로/세로 비율 보존, 대표 사진 배지, 날짜 표시, `대표 사진으로`·`삭제` 액션, 마지막 `+ 사진 추가` 카드.
- **구체적 수정**:
  - `photos.isEmpty`일 때는 310dp `PageView` 대신 컴팩트한 빈 상태 컨테이너(`SasangSemanticColors.surfaceSubtle`, `SasangSemanticRadii.contentCard`, `SasangBorders.subtle`)와 `SasangPrimaryButton(label: tr('사진 추가'))`로 전환.
  - 사진 카드의 정지 기울기(`restingAngle`)와 두꺼운 5dp 흰 프레임을 제거하고, `SasangSemanticRadii.selectionCard`(24dp) + `SasangBorders.subtle` + `SasangElevation.photo`로 정리. `MediaQuery.disableAnimationsOf(context)` 시 스크롤 변형 제거.
  - 액션 텍스트 색상을 `SasangSemanticColors.accentText` / `SasangSemanticColors.destructiveText`로 WCAG AA 확보.
  - 공통 `SasangSheetDragHandle`·`SasangSheetCloseButton` 적용.
- **공통 토큰/컴포넌트**: `SasangSemanticColors`, `SasangSemanticTypography`, `SasangSemanticRadii`, `SasangBorders`, `SasangElevation.photo`, `SasangPrimaryButton`, `SasangSheetDragHandle`, `SasangSheetCloseButton`.
- **회귀 위험**: 320×568 + textScale 2.0 작은 화면 overflow, 가로 사진 aspect ratio 테스트, 기존 tilt 테스트(`migration_test.dart`).
- **검증**: `test/ui_quality_test.dart` 및 `test/migration_test.dart` 갱신, iOS 시뮬레이터 `18~20` 전후 비교.
- **우선순위**: **P0**

### 영역 2. 북한 방문 확인 UX (`23`)
- **관련 스크린샷**: `23_north_korea_visit_confirm.png`
- **실제 파일 및 위젯**: `lib/features/photos/north_korea_visit_gate.dart`, `lib/screens/map_screen.dart` (`_confirmNorthKoreaVisit`)
- **현재 문제**:
  1. 문구에 물음표 5개(`?????`)가 반복되어 차분한 브랜드 톤과 괴리가 크고, 다중 확인이 장난처럼 과장되어 보임.
  2. 확인 모달이 떠 있는 동안 뒤쪽 앨범의 `사진 추가` 버튼이 로딩 스피너(`CupertinoActivityIndicator`) 상태로 굳어 있어 불필요한 진행감을 줌.
- **유지할 요소**: 3단계 확인 게이트(`NorthKoreaVisitGate.requiredConfirmations = 3`)와 중앙 확인 모달(`showSasangCenterConfirmDialog`) 구조.
- **구체적 수정**:
  - `1/3` 진행 숫자를 숨겨 이스터에그의 반전을 유지하고, 3단계 코믹 확인 문구(`잠깐만요, 북한이요?` → `아니, 진짜로요?` → `거짓말 아니시죠?`, 4개 언어 번역)와 연속 확인 흐름으로 개선.
  - 모달 카드 자체의 반경·그림자·타이포·경고 삼각형 일러스트를 영역 3의 `SasangCenterModal`과 통일.
- **공통 토큰/컴포넌트**: `showSasangCenterConfirmDialog`, `SasangCenterModal`.
- **회귀 위험**: `northKoreaConfirmationMessage` 문자열 단언 테스트(`migration_test.dart`)와 다국어 번역 키 동기화 필요.
- **검증**: `test/migration_test.dart`, `test/visual_review_test.dart`, iOS 시뮬레이터 `23` 비교.
- **우선순위**: **P1**

### 영역 3. 공유·내보내기 시트 및 중앙 진행/실패 모달 (`25~31`)
- **관련 스크린샷**: `25_share_format_sheet.png` ~ `31_share_destination_sheet.png`
- **실제 파일 및 위젯**: `lib/widgets/sasang_ui.dart`, `lib/widgets/sasang_center_modal.dart`, `lib/screens/map_screen.dart`, `lib/features/share/export_progress_dialog.dart`, `lib/features/backup/backup_progress_dialog.dart`
- **현재 문제**:
  1. 5종 Bottom Sheet의 배경(`#FAFAFA`/`#FDFDFD`), 드래그 핸들(`34×5`/`36×5`/없음), 닫기 버튼(`34`/`36`/`44`, 원형/사각형/무배경)이 제각각임.
  2. 중앙 실패 모달(`30`)의 하단 버튼이 우측 정렬 텍스트 + 작은 pill로 되어 있어 확인 모달(`38`)의 균형 잡힌 2열 전체폭 버튼과 불일치함.
  3. `SasangCenterModal`이 `radius 30`, `fontSize 23`, raw 그림자(`blur 28 y 12`)를 사용하고, `_ShareOptionRow`(`31`)가 `w800` 제목으로 과하게 무거움.
- **유지할 요소**: 사진/영상 2행 + 9:16 미리보기 구조, Toss 스타일 중앙 blocking progress 모달, 인코딩 중 허위 퍼센트 미표시 원칙.
- **구체적 수정**:
  - `showSasangSheet` 배경을 `SasangSemanticColors.surface` (`#FFFFFF`), `SasangSemanticRadii.sheet`(28dp), `SasangSemanticColors.sheetScrim`으로 통일.
  - `SasangSheetDragHandle`(36×4)과 `SasangSheetCloseButton`(36dp 원형 시각 크기 + 44dp 최소 터치 영역) 공통 컴포넌트를 추가해 5종 시트 전체에 적용.
  - `SasangCenterModal`을 `SasangSemanticRadii.dialog`(28dp), `SasangElevation.modal`, `SasangMotion.modalEnter`로 정비하고, `ExportProgressDialog`의 종료/재시도 버튼을 확인 모달과 같은 균형 2열 버튼 규격으로 통일.
  - `_ShareOptionRow`와 `_ExportFormatRow`를 `SasangSemanticTypography.optionTitle`(16 w700) 및 공통 구분선(`SasangBorders.hairlineWidth`)으로 정돈.
- **공통 토큰/컴포넌트**: `showSasangSheet`, `SasangSheetDragHandle`, `SasangSheetCloseButton`, `SasangCenterModal`, `SasangElevation.modal`, `SasangSemanticRadii.dialog`.
- **회귀 위험**: `migration_test.dart`의 radius/key 검사 및 `visual_review_test.dart` 골든 갱신 필요.
- **검증**: `flutter test`, `dart run tool/check_design_style.dart`, `25~31` 시뮬레이터 전후 비교.
- **우선순위**: **P0**

### 영역 4. 지도 경계 대비, 선택 컨트롤 및 Floating Navigation (`08~17`)
- **관련 스크린샷**: `08_map_korea_empty.png` ~ `17_map_world_search_results.png`
- **실제 파일 및 위젯**: `lib/features/map/region_map_view.dart`, `lib/screens/map_screen.dart` (`_regionControl`, `_PhotoThumb`), `lib/features/map/map_mode_selector.dart`, `lib/screens/home_shell.dart`
- **현재 문제**:
  1. 미방문 지역 선택 컨트롤(`10`) 좌측에 42×42 단색 진한 파란 원(`SasangColors.accent`)이 우측 `+` 파란 원형 버튼과 중복 경쟁함.
  2. 지도 미방문 지역 경계선(`0x3871717A`, 세계 지도 0.18)이 `#FAFAFA` 배경 위에서 지나치게 옅어 세계 전체보기(`16`)에서 대륙 윤곽이 흐릿함.
  3. `HomeShell` Floating Bottom Navigation이 raw 그림자/테두리와 `w800` 탭 텍스트를 사용해 상단 Floating Control과 시각 톤이 미세하게 다름.
  4. 내 지도 선택 시트(`14`)가 `#FAFAFA` 배경과 무배경 `×` 버튼, `radius 30`을 사용해 다른 시트와 불일치함.
- **유지할 요소**: Full-screen Map, 상단/우측/하단 Floating Overlay 위치 계약(`sasang_layout.dart`), 검색 pill, 세계 지도 한국 중심 초기 배율, 2열 보유 지도 카드 + sticky footer.
- **구체적 수정**:
  - `_PhotoThumb`의 빈 상태를 `SasangSemanticColors.accentSoft` 원형 + `CupertinoIcons.photo` (`SasangSemanticColors.accent`)로 변경해 우측 `+` 버튼을 단일 주요 CTA로 강조.
  - `RegionMapPainter`의 미방문 경계 대비를 대한민국 `0x5271717A` / 세계 `0x5E71717A`(stroke 0.24)로 자연스럽게 상향(방문 사진 경계는 `0xFF52525B`).
  - `HomeShell` 하단 바에 `SasangSemanticColors.surface`, `SasangSemanticRadii.navigation`, `SasangBorders.floating`, `SasangElevation.floating`, `SasangSemanticTypography.tabLabel`(12 w700) 적용.
  - `_OwnedMapSheet` 배경을 `SasangSemanticColors.surface`, `SasangSemanticRadii.sheetTop`(28dp), `SasangSheetDragHandle`, `SasangSheetCloseButton`, `SasangBorders.selected`로 통일.
- **공통 토큰/컴포넌트**: `SasangSemanticColors`, `SasangBorders`, `SasangElevation.floating`, `SasangSemanticTypography.tabLabel`, `SasangSheetDragHandle`, `SasangSheetCloseButton`.
- **회귀 위험**: `migration_test.dart`의 `map-mode-sheet` radius/border width 단언 및 `owned_map_sheet.png` 골든 갱신 필요.
- **검증**: `flutter test`, `08~17` 시뮬레이터 전후 비교.
- **우선순위**: **P0**

### 영역 5. 장소 카드와 빈 목록 UX (`32~34`)
- **관련 스크린샷**: `32_places_empty.png`, `33_places_korea_filled.png`, `34_places_world_filled.png`
- **실제 파일 및 위젯**: `lib/screens/places_screen.dart`
- **현재 문제**:
  1. 빈 상태 카드(`32`)가 정적 컨테이너임에도 그림자(`SasangElevation.low`)를 갖고 있으며, 기록이 없을 때도 우상단 `최신순` 정렬 버튼이 활성 상태로 떠 있음.
  2. 장소 카드(`33`)에서 상위 행정구역 표시가 `item.region.provinceName`을 직접 참조해 다국어 지역명(`localizedProvinceName`)이 누락될 수 있고, 메타 행 간격이 raw 값임.
- **유지할 요소**: 상단 `MapModeSelector` + 정렬 필터 바, 사진 카드 `SasangSemanticRadii.media`(8dp) 및 `SasangElevation.low`, 광고 58dp 예약 영역, 빈 상태의 `지도에서 시작하기` 행동 안내.
- **구체적 수정**:
  - 빈 상태 카드의 정적 그림자를 `SasangElevation.none`으로 제거하고 내부 버튼에 `SasangSemanticSpacing`·`SasangSemanticTypography` 적용. 기록이 없을 때 정렬 버튼을 비활성 시각 표현(dimmed)으로 처리하거나 일관된 터치/상태 유지.
  - 장소 카드 상위 행정구역을 `item.region.localizedProvinceName`으로 개선하고 메타 간격을 `SasangSemanticSpacing.xSmall`로 정돈.
- **공통 토큰/컴포넌트**: `SasangElevation.none`, `SasangBorders.subtle`, `SasangSemanticSpacing`, `SasangSemanticTypography`.
- **회귀 위험**: `migration_test.dart`의 `places-empty-state` `boxShadow` 단언 갱신 필요.
- **검증**: `flutter test`, `32~34` 시뮬레이터 전후 비교.
- **우선순위**: **P1**

### 영역 6. 더보기 설정 그룹, 광고 영역 및 확인 Dialog (`35~41`)
- **관련 스크린샷**: `35_more_top.png` ~ `41_more_clear_data_confirm.png`
- **실제 파일 및 위젯**: `lib/screens/more_screen.dart`, `lib/widgets/ad_banner.dart`
- **현재 문제**:
  1. `더보기` 제목이 `30sp w800` raw 스타일이고, 좌우 여백 `22dp`, 섹션 간격 `32dp`, 행 최소 높이 `60dp`로 세로가 과도하게 늘어져 `계정 및 데이터`가 첫 화면에서 잘림.
  2. 광고 예약 영역(`35`)이 좌우 여백 없이 화면 전체 폭으로 퍼지고 배경(`#F8F8FA`)이 캔버스(`#F7F7F8`)와 거의 구분되지 않음.
  3. 카드 반경 `19`, 로컬 색 상수, `CupertinoColors.systemRed`(WCAG AA 미달 3.55:1) 등 legacy/raw 값이 다수 잔존함.
  4. `언어 · 한국어`가 단일 굵은 문자열로 합쳐져 있어 설정 값 구분이 덜 직관적임.
- **유지할 요소**: 4개 설정 그룹 카드(그림자 없음, border only), 광고 58dp 예약 높이(`AdBannerFrame`), 시스템 `CupertinoActionSheet` 언어 선택 및 확인 Dialog 구조.
- **구체적 수정**:
  - `SasangSemanticColors.canvasSubtle`/`surface`, `SasangSemanticTypography.pageTitle`(28 w700)/`groupLabel`(14 w700)/`bodyStrong`(15 w700), `SasangSemanticRadii.settingsGroup`(20dp), `SasangBorders.subtle`, `SasangSemanticSpacing.pageInset`(20dp) 및 섹션 간격 `xLarge`(24dp)로 전환.
  - 파괴적 메뉴 텍스트를 `SasangSemanticColors.destructiveText`로 변경(WCAG AA 확보).
  - 언어 행은 좌측 `언어`, 우측 보조 텍스트(`한국어`) + chevron으로 정리(기존 Key 호환 유지).
  - `_MoreAdArea`에 좌우 `pageInset` 여백을 적용하고 `AdBanner` placeholder에 미세한 테두리(`SasangBorders.subtle`)와 `SasangSemanticColors.surface` 배경을 부여해 카드 리듬과 정렬(높이 58dp 계약 유지).
- **공통 토큰/컴포넌트**: `SasangSemanticColors`, `SasangSemanticTypography`, `SasangSemanticRadii.settingsGroup`, `SasangBorders.subtle`, `AdBannerFrame`.
- **회귀 위험**: `migration_test.dart`의 `borderRadius: 19` 및 `CupertinoColors.systemRed` 단언, `settings_group_cards.png` 골든 갱신 필요.
- **검증**: `flutter test`, `35~41` 시뮬레이터 전후 비교.
- **우선순위**: **P1**

### 영역 7. 지도 상점 상품 카드 및 상세 시트 (`42~45`)
- **관련 스크린샷**: `42_map_store_list.png` ~ `45_map_store_product_sheet.png`
- **실제 파일 및 위젯**: `lib/screens/map_store_screen.dart`, `lib/widgets/sasang_ui.dart` (`SasangPrimaryButton`)
- **현재 문제**:
  1. 상단 설명에 고정폭 `SizedBox(width: 330)`이 들어가 한국어 끝 글자 `"요."`가 홀로 줄바꿈됨(`42`).
  2. 비활성 `SasangPrimaryButton`(`출시 예정`, `45`)이 밝은 회색 배경(`#E4E4E7`) 위에 흰색 텍스트를 써서 대비가 1.3:1 미만으로 거의 읽히지 않음.
  3. 상세 시트(`45`) 닫기 버튼이 사각형(`radius 8`)이고 드래그 핸들이 없음.
  4. 상품 카드의 `출시 예정` 배지(`10sp`)와 설명(`11sp`)이 지나치게 작고 카드 중앙을 끊어 밀도가 어수선함.
- **유지할 요소**: 2열 국가 지도 그리드, 국가별 벡터 미리보기, 검색 및 빈 결과 상태, 하단 상세 시트 구조.
- **구체적 수정**:
  - `SasangPrimaryButton` 비활성 상태 텍스트 색상을 `SasangSemanticColors.tertiaryTextAccessible` / `disabledContent`로 개선해 대비 확보.
  - 상단 설명의 고정폭 `330` 제거 및 좌우 여백 `SasangSemanticSpacing.pageInset`(20dp) 통일.
  - 카드 내부를 `SasangSemanticTypography.bodyStrong`/`caption`(12sp)으로 가독성 상향하고, `출시 예정` 상태를 카드 하단 가격 행 우측의 정돈된 보조 라벨로 배치해 미리보기·제목·설명·가격 흐름을 매끄럽게 정리.
  - 상세 시트(`45`)에 `SasangSheetDragHandle`과 `SasangSheetCloseButton`, `SasangSemanticTypography.sheetTitle` 적용.
- **공통 토큰/컴포넌트**: `SasangPrimaryButton`, `SasangSheetDragHandle`, `SasangSheetCloseButton`, `SasangSemanticRadii`, `SasangSemanticTypography`.
- **회귀 위험**: `migration_test.dart`의 320×568 + textScale 2.0 2열 그리드 테스트 및 `primary_button_states.png` 골든 갱신 필요.
- **검증**: `flutter test`, `42~45` 시뮬레이터 전후 비교.
- **우선순위**: **P0** (비활성 버튼 가독성 및 시트 통일) / **P1** (카드 밀도)

### 영역 8. 약관 및 앱 정보 화면 (`46~49`)
- **관련 스크린샷**: `46_info_privacy.png` ~ `49_info_open_source_licenses.png`
- **실제 파일 및 위젯**: `lib/screens/info_detail_screen.dart`
- **현재 문제**:
  1. raw 색상(`Color(0xFF52525B)`), `w800` 페이지 제목, `radiusContentCard` 그룹 카드 등 토큰 미전환 요소가 남아 있음.
  2. 앱 정보 상세 그룹 카드가 더보기 설정 그룹(`radiusSettingsGroup` 20dp)과 반경이 미세하게 다름.
- **유지할 요소**: `legalBody` 16sp/1.68 장문 가독성, `info-effective-date-*` 메타 표시, 앱 아이콘·버전·라이선스 구성, Flutter 표준 `LicensePage` (`49`).
- **구체적 수정**:
  - `SasangSemanticColors`, `SasangSemanticTypography.pageTitle`(28 w700)/`sectionTitle`(18 w700)/`legalBody`(16/1.68)/`body`(15), `SasangSemanticSpacing.documentInset`(24dp), `SasangSemanticRadii.settingsGroup`(20dp), `SasangBorders.subtle`로 정리.
- **공통 토큰/컴포넌트**: `SasangSemanticTypography`, `SasangSemanticSpacing`, `SasangSemanticRadii.settingsGroup`, `SasangBorders.subtle`.
- **회귀 위험**: 낮음 (`migration_test.dart`의 320×568 scale 2.0 스크롤 테스트 통과 유지).
- **검증**: `flutter test`, `46~49` 시뮬레이터 전후 비교.
- **우선순위**: **P2**

### 영역 9. 9:16 내보내기 이미지 및 타임라인 영상 (`50~53`)
- **관련 스크린샷**: `50_export_image_korea.png`, `51_export_image_world.png`, `52_export_video_korea.mp4`, `53_export_video_world.mp4`
- **실제 파일 및 위젯**: `lib/features/share/map_share_service.dart` (`_MapShareRenderer`)
- **현재 문제**:
  1. 세계 지도 내보내기(`51`)에서 지도가 화면 중앙의 좁은 띠로만 표시되고 상하 빈 여백이 과도하며, 미방문 국가 경계선이 너무 옅어 대륙 형태가 희미함.
  2. 대한민국 지도 내보내기(`50`)도 `mapTop: 0.22 / mapHeight: 0.58`로 지도 영역 대비 상하 여백이 다소 큼.
  3. 지도 영역과 배경(`#FAFAFA`)의 경계 대비가 약하고, 항로 점선과 도착 펄스 대비를 조금 더 선명히 다듬으면 영상 가독성이 크게 향상됨.
- **유지할 요소**: 1080×1920 PNG 및 720×1280 30fps H.264 MP4 규격, `사상` 브랜드 헤더, `나의 대한민국 여행`/`나의 세계 여행` 제목, 하단 여행지·날짜·진행 바 레이아웃(진행 바 좌표 테스트 포함).
- **구체적 수정**:
  - 지도 영역을 `mapTop: height * .175`, `mapHeight: height * .625`로 확장하고, `RegionMapPainter`의 향상된 경계 대비를 내보내기에도 자동 반영.
  - 세계 지도 1:1 정적 내보내기 시 가로 여백을 `width * .045`로 줄여 세계 지도가 9:16 캔버스 폭을 시원하게 채우도록 개선.
  - 하단 진행 바(`height * .94`, `margin = width * .075`) 위치와 색상 계약은 유지(`map_share_integration_test.dart` 픽셀 검증 호환).
  - 항로 활성 점선과 완료 점선의 선명도를 미세 보정해 영상(`52~53`)에서 이동 경로가 또렷이 보이도록 개선.
- **공통 토큰/컴포넌트**: 렌더링 도메인 예외 영역(`10-screen-exceptions.md`)이므로 색상 토큰(`SasangSemanticColors`)만 참조하고 좌표·stroke는 도메인 값으로 유지.
- **회귀 위험**: `integration_test/map_share_integration_test.dart`의 진행 바 픽셀 단언(y=1805, x=150/500) 확인 필수.
- **검증**: `integration_test/map_share_integration_test.dart` 및 iOS 시뮬레이터 `50~53` 재추출 비교.
- **우선순위**: **P0**

### 영역 10. 온보딩 및 로그인 화면 (`01~06`)
- **관련 스크린샷**: `01_onboarding_1_language.png` ~ `06_login_start.png`
- **실제 파일 및 위젯**: `lib/screens/onboarding_screen.dart`, `lib/screens/login_screen.dart`
- **현재 문제**:
  1. 언어 선택 카드(`01`)가 선택 시 배경(`#EAF4FF`) + 테두리(`1.4`) + 파란 글자(`#007AFF`) + 파란 체크 아이콘의 **4중 신호**를 동시에 사용해 원칙(최대 2신호)을 초과함.
  2. 온보딩 2~5단계(`02~05`)에서 큰 일러스트 카드 바로 아래에 46×46 원형 장식 아이콘이 중복 배치되어 세로 공간을 차지하고 시선을 분산시킴.
  3. `_VisualCard`에 과한 그림자(`blur 28 y 12`)와 `radius 32`, raw 색상/간격이 사용됨.
  4. 로그인 화면(`06`) 앱 아이콘 카드의 그림자와 본문 색상이 legacy 값임.
- **유지할 요소**: 온보딩 5단계 구성, 4개 언어 즉시 전환, 사진·지도·여정·프라이버시 도메인 일러스트레이션, scale 2.0 작은 화면 스크롤 분기, 로그인 화면 브랜드 로고와 `시작하기` CTA.
- **구체적 수정**:
  - 언어 선택 카드 선택 상태를 `accentSoft` 배경 + `SasangBorders.selected` 테두리 + `textPrimary` 텍스트(체크 아이콘은 `accentText`로 절제해 텍스트 색 중복 강조 제거, 명확한 2신호 체계)로 정리.
  - 온보딩 2~5단계의 중복 46×46 원형 장식 아이콘을 제거해 일러스트레이션 → 제목 → 설명으로 깔끔한 시각 흐름 구성.
  - `_VisualCard`를 `SasangSemanticRadii.sheet`(28dp), `SasangBorders.subtle`, `SasangElevation.low`로 정돈하고, 온보딩·로그인 타이포/간격을 `SasangSemanticTypography.display`/`body` 및 `SasangSemanticSpacing`으로 전환.
- **공통 토큰/컴포넌트**: `SasangSemanticColors`, `SasangSemanticTypography`, `SasangSemanticRadii`, `SasangBorders`, `SasangElevation.low`, `SasangPrimaryButton`.
- **회귀 위험**: 4개 언어 × scale 1.0/1.3/2.0 × 320×568 접근성 테스트(`ui_quality_test.dart`).
- **검증**: `test/ui_quality_test.dart`, `01~06` 시뮬레이터 전후 비교.
- **우선순위**: **P1**

---

## 3. 우선순위 요약

| 우선순위 | 개선 항목 | 핵심 기대 효과 |
|---|---|---|
| **P0** | 지역 사진 앨범 빈 상태 컴팩트화 및 캐러셀 과도한 장식 제거 (`18~20`) | 310dp 빈 박스 제거, 사진 중심 위계 회복 |
| **P0** | 5종 Bottom Sheet 공통 shell chrome 통일 (`14`, `18`, `22`, `25`, `31`, `45`) | 배경·핸들·닫기 버튼·제목 일관성 확보 |
| **P0** | 선택 지역 빈 상태 파란 원 중복 제거 및 지도 경계 대비 개선 (`08~17`) | CTA 단일 초점, 세계/국내 지도 가독성 향상 |
| **P0** | 비활성 `SasangPrimaryButton` 텍스트 대비 개선 (`45`) | WCAG 접근성 결함 해소 |
| **P0** | 9:16 내보내기 이미지·영상 지도 크기 및 경계 대비 개선 (`50~53`) | 공유 결과물의 시각 완성도 대폭 향상 |
| **P1** | 중앙 모달 반경·그림자·실패 버튼 정렬 통일 (`23`, `26~30`, `38~39`) | 확인/진행/실패 모달의 일관된 규격 |
| **P1** | 온보딩 선택 과강조(4신호→2신호) 및 중복 아이콘 제거 (`01~05`) | 차분한 첫인상과 깔끔한 시선 흐름 |
| **P1** | 더보기 여백·밀도·광고 정렬·destructive 대비 개선 (`35~41`) | 한 화면 정보 밀도와 WCAG AA 확보 |
| **P1** | 지도 상점 설명 줄바꿈 오류 수정 및 카드 밀도 정리 (`42~45`) | 고아 글자 제거 및 스캔 가독성 개선 |
| **P1** | 장소 빈 상태 그림자 제거 및 지역명 다국어 정합성 (`32~34`) | 불필요한 부유감 제거 |
| **P2** | 약관·앱 정보 화면 Semantic Token 정리 (`46~48`) | 문서·설정 화면 간 반경/타이포 통일 |

## 4. 사용자 시각 리뷰 반영 결과

전후 스크린샷 비교 검토를 거쳐 아래 항목을 최종 채택·보존했습니다.

| 영역 | 최종 결정 | 내용 |
|---|---|---|
| 1. 지역 사진 앨범 (`18~20`) | 기존 유지 | 빈 앨범 추가 카드와 기울기·폴라로이드 캐러셀 감성 보존 |
| 2-1. 선택 지역 컨트롤 (`10`) | 기존 유지 | 미방문 지역 좌측 파란 원 썸네일 보존 |
| 2-2. 지도 경계 대비 (`08~17`) | 개선 채택 | 국내·세계 미방문 경계선 대비 강화 및 내 지도 시트 껍질 통일 |
| 3. 중앙 모달 (`23`, `26~30`, `38~41`) | 신규 디자인 | 프로스트 블러 백드롭 + 여유로운 `344dp` 화이트 카드 + 전용 벡터 애니메이션(종이비행기·백업 사진 폴더·둥근 경고 삼각형·로그아웃 도어·코랄 삭제 휴지통) + 쉬머/글라이딩 Progress Bar + 균형 2열 필 버튼으로 전체 확인·진행·실패 모달 통일 |
| 4. 장소 탭 빈 화면 (`32`) | 신규 디자인 | `장소` 페이지 타이틀 + 우측 소프트 그레이 지도 필(빈 상태 정렬 숨김) + 열린 캔버스 중앙 고스트 장소 카드(점선 사진 슬롯·사상 블루 핀) + 단단한 차콜 블랙(`#18181B`) Pill CTA |
| 5. 더보기·지도 상점 (`35~45`) | 개선 채택 | 광고 정렬, 24dp 섹션 리듬, 언어 행 분리, 고아 줄바꿈 제거, 카드 하단 가격·상태 정돈, 비활성 버튼 WCAG AA 대비 |
| 6-1. 온보딩 언어 선택 (`01`) | 기존 유지 | 4개 언어 선택 시 기존 파란 강조 스타일 보존 |
| 6-2. 온보딩 일러스트 (`02~05`) | 개선 채택 | 중복 46×46 원형 아이콘 제거 및 간결한 일러스트 흐름 채택 |
| 6-3. 9:16 내보내기 (`50~53`) | 개선 채택 | 대한민국·세계 지도 크기 확장 및 선명한 경계 대비 채택 |
