# Velour 1.2 · Premiere 피부 보정

**[맥용 사용설명서](docs/Velour-Mac-KO.pdf)**　·　**[윈도우용 사용설명서](docs/Velour-Windows-KO.pdf)**

## 처음 설치할 때

Claude 앱의 **코드 모드**에서 이 컴퓨터의 폴더를 고르고 아래 문장을 보내세요. Mac에서도 같은 주소를 사용합니다.

```text
https://github.com/wonhp1/velour-windows 내려받고 CLAUDE.md를 읽어줘.
내 컴퓨터에 맞게 벨루어를 설치하고 설정해 줘.
```

Premiere Pro 2022 이상과 macOS 12 이상(Apple Silicon·Intel) 또는 Windows 10·11(Intel·AMD x64)이 필요합니다. Windows용은 시험판이며 ARM은 지원하지 않습니다. 서명 없는 구성 요소가 있으니 출처를 확인하세요. Adobe 로그인과 관리자 승인은 직접 하세요.

## 설치한 뒤

1. Premiere를 다시 열고 영상을 타임라인에 올린 다음 **V1 영상 클립**을 하나만 선택하세요.
2. **창 → 확장명 → Velour**에서 **Velour 넣기**를 한 번 누르세요. 사용설명서 2쪽에 클릭할 곳을 표시했습니다.
3. 패널이 없으면 3쪽처럼 **창 → 효과**에서 Velour를 검색해 클립에 끌어 놓으세요. 이미 넣었다면 이 단계는 건너뛰세요.
4. 4쪽에서 보정 전후를 비교하고 **인식 영역 보기**를 끈 뒤 영상을 내보내세요.

<details>
<summary>직접 설치 방법과 설치 범위</summary>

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

원본 다운로드　[Mac DMG](https://github.com/wonhp1/velour-windows/releases/download/v1.2.0-mac/Velour_1.2.0.dmg) · [Windows 시험판 ZIP](https://github.com/wonhp1/velour-windows/releases/download/v1.2.0/Velour-1.2.0-Windows-trial.zip)

</details>

<details>
<summary>테스트 결과와 파일 검증</summary>

## 무엇을 확인했나요?

| 항목 | 확인 범위 |
| --- | --- |
| Mac 한국어 Premiere | 샘플에 피부 보정, 저장 후 다시 열기, 영상과 소리 내보내기 확인 |
| Parallels Windows 11 ARM | 별도 진단 환경에서 효과와 모델로 90프레임 처리. Premiere는 GPU 호환성 경고와 기기 활성화 제한으로 편집 화면에 진입하지 못함 |
| 실제 Windows x64 Premiere | [Windows 테스트 기록](https://github.com/wonhp1/velour-windows/commit/c33a2f9468329a3eb446478a6338cfdd4811cc6a)에서 효과 적용, 한글 항목, 얼굴 인식과 피부 밝기 조절 확인. 프로젝트 재열기와 내보내기는 미확인 |
| [Mac 자동 검사](https://github.com/wonhp1/velour-windows/actions/workflows/macos.yml) | 운영체제 감지와 임시 폴더 복사 시험. 수동 실행 시 공개 DMG와 내부 파일 14개 검사 |
| [Windows 자동 검사](https://github.com/wonhp1/velour-windows/actions/workflows/windows.yml) | 테스트 파일로 재설치와 충돌 방지를 검사. 수동 실행 시 공개 원본의 다운로드와 압축 해제, 파일 해시도 검사. Adobe 앱이나 시험판은 실행하지 않음 |

[Claude 작업 순서](CLAUDE.md) · [Windows 파일 해시](checksums.json) · [Mac 효과 해시](macos/effect.sha256) · [Mac 패널 해시](macos/panel.sha256) · [Claude Code의 프로젝트 안내 파일](https://code.claude.com/docs/en/memory) · [Adobe Windows ARM 확장 지원 안내](https://helpx.adobe.com/creative-cloud/apps/integration-with-other-apps/manage-plugins/winarm-support-for-uxp-plugins.html)

</details>
