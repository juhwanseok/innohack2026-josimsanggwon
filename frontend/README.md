# 첫낚시

해운대 미포를 배경으로 한 초보 낚시인용 Flutter 웹 프론트엔드입니다. 홈에서 장비 대여, 장소 추천, 장비 세팅, 사진 지도로 이동합니다. 오른쪽 위 해운대구 메뉴에서 출조 준비와 업소 화면을 열 수 있습니다.

## 실행

이 디렉터리에서 `flutter pub get` 후 `flutter run -d chrome`을 실행합니다. 방문자 홈은 `/#/home`, 업소 예약장은 `/#/shop`입니다.

## 시연 데이터

예약·수령·반납, 촬영 및 어종 추정은 Figma의 시연 예시를 표시합니다. 별점, 후기, 장비 선택, 단계 완료 상태는 현재 실행 중인 앱에서 유지됩니다.

## 검증

`flutter analyze`, `flutter test`, `flutter build web`으로 확인합니다. 일부 Windows Flutter SDK에서 한글 경로로 셰이더를 빌드할 때 오류가 발생하면 영문 경로에서 빌드할 수 있습니다.

## 디자인

화면별 텍스트, 레이아웃, 연결 정보는 `assets/screens`, Figma에서 가져온 그림은 `assets/art`에 있습니다. Noto Sans KR의 라이선스는 `assets/fonts/OFL.txt`에 포함되어 있습니다.
