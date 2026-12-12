# Velour 1.2 · Mac과 Windows

**Claude 앱에서 코드 모드를 열고 이 컴퓨터의 로컬 폴더를 선택한 뒤 아래 문장을 보내세요.** 두 운영체제에서 같은 문장을 사용합니다.

```text
https://github.com/wonhp1/velour-windows 내려받고 CLAUDE.md를 읽어줘. 내 OS와 CPU를 먼저 감지하고 벨루어 설치부터 Premiere 보정 테스트까지 해줘.
```

이미 이 저장소를 Claude Code로 열었다면 **“벨루어 설치하고 테스트해줘”** 라고 하세요. 기존 주소를 유지해 저장소 이름에 windows가 들어갑니다. Mac도 이 주소를 사용합니다.

**[Mac과 Windows 통합 안내서 열기](docs/Velour-Combined-KO.pdf)** · [PDF 바로 받기](https://github.com/wonhp1/velour-windows/raw/refs/heads/main/docs/Velour-Combined-KO.pdf)

첫 쪽에서 설치를 시작하세요. 내려받은 PDF에서 **Mac(2~3쪽)** 또는 **Windows(4~5쪽)** 를 누르면 실제 Premiere 화면을 보면서 효과 넣기, 얼굴 인식 확인, 보정과 내보내기를 따라 할 수 있습니다. 한 운영체제만 쓰면 아래의 3쪽짜리 안내서를 선택하세요.

| Claude가 감지한 환경 | 자동 선택하는 원본 | PDF 안내서 |
|---|---|---|
| macOS 12 이상 · Apple Silicon 또는 Intel | [Mac DMG](https://github.com/wonhp1/velour-windows/releases/download/v1.2.0-mac/Velour_1.2.0.dmg) | [맥용 PDF](docs/Velour-Mac-KO.pdf) |
| Windows 10·11 · Intel 또는 AMD x64 | [Windows 시험판 ZIP](https://github.com/wonhp1/velour-windows/releases/download/v1.2.0/Velour-1.2.0-Windows-trial.zip) | [윈도우용 PDF](docs/Velour-Windows-KO.pdf) |

Windows ARM은 이 시험판에서 지원하지 않습니다. 두 원본 모두 GitHub 로그인 없이 받을 수 있습니다. 운영체제를 직접 선택하거나 배치 파일과 설치 패키지를 따로 실행할 필요가 없습니다.

## 시작 전에

- 이 컴퓨터에서 Adobe Premiere Pro 2022 이상이 편집 화면까지 열리는지 확인하고 작업을 저장하세요.
- 정면 얼굴이 보이는 짧은 영상을 준비하세요. Adobe 로그인과 관리자 승인은 직접 하세요.
- Claude의 화면 조작 권한이 없으면 화면에서 확인할 항목을 안내받을 수 있습니다.

## Mac에서 직접 설치

Claude 없이 처음 설치하려면 Premiere, After Effects, Media Encoder에서 작업을 저장하고 앱을 종료하세요. 내려받은 저장소 폴더에서 터미널을 열고 `sh setup.sh Check`로 기존 설치를 확인하세요. 설치가 필요한 경우 아래 한 줄로 DMG와 한글 호환 파일을 검증하고 설치합니다. 관리자 승인은 Mac에서 직접 하세요.

```sh
sh setup.sh Fetch && sh setup.sh Inspect && sh setup.sh Install && sh setup.sh Verify
```

`Velour.plugin=match`, `kosh.velour=known-patch`가 나오면 한글 호환 패널까지 설치된 상태입니다. 두 항목이 모두 `match`라면 [기존 패널 업데이트](docs/mac.md#한글-호환-수정)를 확인하세요. 원본 DMG의 PKG는 따로 실행하지 마세요.

## Windows에서 직접 설치

Claude 없이 설치하려면 Premiere를 저장하고 닫은 뒤, 이 저장소 폴더에서 PowerShell을 열고 아래 한 줄을 실행하세요. 원본 ZIP 다운로드, SHA-256 검사, 관리자 승인 창, 파일 복사와 검증까지 한 번에 진행됩니다. UAC 창이 뜨면 **예**를 누르세요.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\Velour.ps1 -Action Install
```

`-ExecutionPolicy Bypass`는 이 실행에만 적용되며 PC의 실행 정책을 바꾸지 않습니다. 끝나면 `powershell -NoProfile -ExecutionPolicy Bypass -File .\Velour.ps1 -Action Verify`로 확인할 수 있습니다.

## 설치 범위

Claude는 [첫 단계](CLAUDE.md)에서 운영체제와 CPU를 확인합니다. [맥용 절차](docs/mac.md) 또는 [윈도우용 절차](docs/windows.md)에 따라 해당 파일만 받고 원본과 내부 파일의 SHA-256을 대조합니다. 기존 설치가 일치하면 다시 설치하지 않습니다. 확인할 수 없는 파일이 있으면 중단합니다.

두 운영체제의 한글 처리 방식은 다릅니다.

- **Mac**에서는 새로 설치할 때 한글 호환 패널을 포함합니다. 영문 Premiere에서 한글이 깨져도 패널과 효과의 수치가 연결되도록 합니다. Premiere의 표시 언어는 바꾸지 않습니다.
- **Windows**에서는 시스템 코드 페이지가 949일 때 `Velour.aex`의 한글 이름 44개를 CP949로 바꾸고 결과를 SHA-256으로 확인합니다. 설치된 같은 버전의 이름 인코딩만 다르면 `outdated`로 표시하며 설치 도구로 교체할 수 있습니다.

설치 도구는 Premiere 효과와 패널만 설치합니다. Mac용 추가 명령어 도구와 Claude 스킬은 설치하지 않습니다. 두 원본에는 개발자 서명이 없는 구성 요소가 있습니다. 기존 AI Retouch를 삭제하거나 패널 보안 설정을 바꾸지 않습니다. 보안 경고가 뜨면 출처를 확인하세요.

## 설치 확인

1. Premiere를 다시 열고 타임라인에서 얼굴이 보이는 영상 클립을 하나만 선택합니다.
2. **Mac**은 **창 > 확장명 > Velour**에서 **Velour 넣기**를 한 번 누릅니다. **Windows** 또는 패널이 보이지 않는 Mac은 **창 > 효과**에서 Velour를 검색해 클립에 끌어 놓습니다. 이미 적용했다면 이 단계를 건너뛰세요.
3. **창 > 효과 컨트롤 > Velour > 피부**에서 ‘피부 매끄럽게’를 40으로 바꿔 봅니다. ‘인식 영역 보기’로 얼굴 위치를 확인한 다음 체크를 해제하세요.
4. Velour 왼쪽의 **fx**로 전후를 비교하고 효과를 다시 켭니다. **파일 > 내보내기 > 미디어**에서 H.264로 새 파일을 저장하세요.

## 무엇을 확인했나요?

| 항목 | 확인 범위 |
| --- | --- |
| Mac 한국어 Premiere | 샘플에 피부 보정, 저장 후 다시 열기, 영상과 소리 내보내기 확인 |
| Parallels Windows 11 ARM | 별도 진단 환경에서 효과와 모델로 90프레임 처리. Premiere는 GPU 호환성 경고와 기기 활성화 제한으로 편집 화면에 진입하지 못함 |
| 실제 Windows x64 Premiere | [Windows 테스트 기록](docs/Velour-Windows-KO.pdf)에 효과 적용, 한글 항목, 얼굴 인식과 피부 밝기 조절 확인. 프로젝트 재열기와 내보내기는 미확인 |
| [Mac 자동 검사](https://github.com/wonhp1/velour-windows/actions/workflows/macos.yml) | 운영체제 감지와 임시 폴더 복사 시험. 수동 실행 시 공개 DMG와 내부 파일 14개 검사 |
| [Windows 자동 검사](https://github.com/wonhp1/velour-windows/actions/workflows/windows.yml) | 테스트 파일로 재설치와 충돌 방지를 검사. 수동 실행 시 공개 원본의 다운로드와 압축 해제, 파일 해시도 검사. Adobe 앱이나 시험판은 실행하지 않음 |

[Claude 작업 순서](CLAUDE.md) · [Windows 파일 해시](checksums.json) · [Mac 효과 해시](macos/effect.sha256) · [Mac 패널 해시](macos/panel.sha256) · [Claude Code의 프로젝트 안내 파일](https://code.claude.com/docs/en/memory) · [Adobe Windows ARM 확장 지원 안내](https://helpx.adobe.com/creative-cloud/apps/integration-with-other-apps/manage-plugins/winarm-support-for-uxp-plugins.html)
