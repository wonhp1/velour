# Mac 설치

`sh ./setup.sh Detect`로 macOS arm64 또는 x86_64가 확인된 경우에만 진행한다. 저장소 루트에서 실행하고 처음부터 관리자 권한으로 열지 않는다. Mac의 PowerShell에서는 같은 작업을 `./Velour.ps1 -Action Check`처럼 실행할 수 있다.

## 1. 설치 상태 확인

1. `sh ./setup.sh Check`로 macOS 12 이상, Premiere 2022 이상, 설치된 파일을 확인한다. 앱을 다른 곳에 설치했다면 실제 앱의 절대 경로를 환경 변수 `VELOUR_PREMIERE_APP`에 지정한다.
2. Premiere가 편집 화면까지 열리는지 확인한다. 앱이 없다면 사용자와 상의해 Adobe Creative Cloud에서 준비한다. GPU 오류나 활성화 문제가 있으면 먼저 원인을 알린다.
3. 효과가 `match`이고 패널이 `known-patch`라면 한글 호환 수정본이 이미 설치된 상태다. `sh ./setup.sh Verify`로 확인한 뒤 공통 보정 단계로 이동한다. `duplicate`나 `conflict`면 삭제하거나 교체하지 않는다.
4. 두 항목이 모두 `match`면 배포 당시의 원본 패널이다. DMG를 다시 받지 않는다. 아래 한글 호환 수정 절차를 따른다. 단순 점검을 요청했다면 현재 상태만 안내한다.

## 한글 호환 수정

새 Mac 설치는 [한글 호환 파일](../macos/korean/host.jsx)을 포함한다. 원본 DMG만 따로 받으면 이 수정이 포함되지 않는다. 영문 Premiere에서 한글 속성 이름이 깨져도 패널이 해당 값을 읽고 쓸 수 있도록 한다. Premiere 자체의 표시 언어나 효과 컨트롤의 글꼴은 변경하지 않는다.

기존 원본 패널을 사용 중이라면 Claude에게 **“맥용 한글 호환 수정본을 적용해줘”** 라고 요청할 수 있다.

1. 원본과 동일한 패널에서 `jsx/host.jsx` 한 파일만 백업하고 교체한다고 안내한다. 사용자가 업데이트에 동의하면 Premiere, After Effects, Media Encoder를 저장하고 종료한 뒤 저장소 루트에서 `sh ./setup.sh PatchKorean`을 실행한다. 이 명령은 Mac의 셸에서만 사용한다.
2. 원본 백업은 `~/Library/Application Support/VelourPanelBackups/` 아래에 남는다. 시스템 공용 패널이면 관리자 인증이 필요할 수 있다. 다른 버전이나 사용자 수정본을 발견하면 중단한다.
3. `sh ./setup.sh Verify`에서 `kosh.velour=known-patch`를 확인한다. Premiere를 다시 열고 한 클립에서 패널 수치가 효과 컨트롤에 전달되는지 확인한다. Windows에는 이 파일을 복사하지 않는다.

## 2. 원본 확인

- `sh ./setup.sh Fetch`를 실행한다. 저장소의 input, 사용자의 다운로드 폴더, 저장소 루트에서 Velour_1.2.0.dmg를 먼저 확인하고, 없으면 [공개 릴리스의 원본](https://github.com/wonhp1/velour-windows/releases/download/v1.2.0-mac/Velour_1.2.0.dmg)을 받는다. 사용자가 다른 경로를 지정한 경우 Fetch, Inspect, Install 명령의 마지막 인자에 해당 경로를 따옴표로 감싸 넣는다.
- `sh ./setup.sh Inspect`로 DMG, 원본 효과 8개, 패널 6개, 저장소의 한글 호환 파일을 각각 확인한다. DMG를 읽기 전용으로 열고 임시 폴더에 패키지를 풀어 확인한다. 원본 SHA-256은 `ffd1d87c791dd6bb5c9e0a48bde1cc1c8fd7a44918c3550babc909a3d47aad79`이다. 해시가 다르면 중단한다.
- 원본 설치 패키지에는 개발자 서명이 없다. 원본 PKG와 제거 명령은 실행하지 않는다. PKG를 직접 실행하면 이전 Velour와 AI Retouch를 지우고, 서명 없는 Adobe 패널을 허용하는 설정과 Claude 스킬을 바꿀 수 있다.

## 3. 설치와 확인

사용자에게 변경 사항을 알리고 필요한 승인을 받는다. Premiere, After Effects와 Media Encoder의 작업을 저장하고 종료한 뒤 `sh ./setup.sh Install`을 실행한다. 누락된 항목만 설치한다.

- 효과 위치는 `/Library/Application Support/Adobe/Common/Plug-ins/7.0/MediaCore/Velour.plugin`이다.
- 패널 위치는 `~/Library/Application Support/Adobe/CEP/extensions/kosh.velour`이다. 이미 시스템 패널이 있으면 사용자 패널을 중복 설치하지 않는다.

효과 폴더가 보호된 경우 시스템 파일 쓰기에만 관리자 인증이 필요하다. 인증을 받을 수 없는 채팅 셸에서는 사용자가 로컬 터미널에서 실행할 수 있게 저장소 절대 경로와 Install 명령을 한 줄로 제공한다. 전체 스크립트를 sudo로 실행하거나 사용자 암호를 받아 대신 입력하지 않는다. Gatekeeper, 격리 속성, 패널 보안 설정을 바꾸지 않는다.

설치 후 `sh ./setup.sh Verify`를 실행하고 [공통 보정 단계](../CLAUDE.md)로 돌아간다. 효과만 보이면 창 > 효과에서 직접 적용하고 패널의 상태는 별도로 기록한다.
