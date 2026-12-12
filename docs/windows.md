# Windows x64 설치

## 1. 실제 Windows에서 준비

- 이 저장소를 내려받은 폴더에서 실행한다. 로컬 Windows의 64비트 Windows PowerShell 또는 PowerShell 7을 사용한다. 원격 샌드박스나 WSL에 설치하지 않는다. 신뢰할 수 있는 원본 저장소 주소는 https://github.com/wonhp1/velour-windows 이다.
- `Velour.ps1`, `Velour.Core.ps1`과 `checksums.json`을 검토하고 먼저 일반 권한으로 `.\Velour.ps1 -Action Check`를 실행한다. 실행 정책 때문에 막히면 아래 3단계의 실행 정책 안내를 따른다. 기본 동작은 읽기 전용이다. ARM64에서는 이 플러그인 설치를 중단한다. 32비트 셸만 문제라면 64비트로 다시 연다.
- Premiere를 찾지 못하면 사용자 지정 설치 위치를 확인하고 실제 Adobe 실행 파일의 절대 경로를 `-PremiereExe` 인자로 후속 명령에도 넘긴다. 없다면 사용자와 상의해 Adobe Creative Cloud에서 Windows용을 준비한다. 구매, 구독, 다른 기기의 로그아웃은 하지 않는다.
- Premiere 편집 화면이 열리는지 먼저 확인한다. GPU·활성화 경고가 뜨면 그 원인을 기록하고 해결되기 전에는 설치하지 않는다. 영상 앱이 열려 있다면 사용자가 저장하고 종료할 수 있게 한다. 강제 종료하지 않는다.
- 효과와 패널 모두 match면 Verify로 파일을 확인하고 CLAUDE.md의 공통 보정 단계로 이동한다. conflict면 기존 폴더나 설정을 건드리지 않고 기존 버전을 확인한다. AI Retouch를 지우지 않는다.

## 2. 원본 ZIP 확보

- 먼저 이 폴더 아래 input과 사용자의 다운로드 폴더에서 Velour 1.2.0 Windows ZIP만 확인한다. 가지고 있는 ZIP은 아래 명령에 `-Zip '절대 경로'`를 추가해 사용한다. 다른 출처에서 파일을 검색하지 않는다.
- 없으면 `.\Velour.ps1 -Action Fetch`로 공개 릴리스에서 원본을 받는다. GitHub 로그인이나 GitHub CLI 설치는 필요 없다. 원본 SHA-256은 `b2e8905e74cdd7f1e23a95011c93c70d6f79687ba3b70e59b239cc6e00eb1834`이다.
- 자동 다운로드가 실패하면 [같은 공개 ZIP](https://github.com/wonhp1/velour-windows/releases/download/v1.2.0/Velour-1.2.0-Windows-trial.zip)을 사용한다. GitHub에서 제공하는 소스 코드 압축 파일과 구분한다. 로그인이나 토큰은 요청하지 않는다. 내려받은 ZIP은 반드시 아래 절차로 검증한다.
- 원본 Velour.aex의 효과 이름은 UTF-8이라 시스템 코드 페이지가 949인 한국어 Windows의 Premiere에서 깨진다. 설치 도구는 이때 원본을 검증한 뒤 이름 44개만 CP949로 바꾸고, 결과를 checksums.json의 `cp949.sha256`과 대조한다. 다른 바이트와 파일 크기는 바뀌지 않는다. Check 출력의 `효과 이름` 줄에서 선택된 방식을 확인할 수 있고, `-NameEncoding UTF8` 또는 `CP949`로 직접 정할 수 있다. 다른 방식으로 설치된 같은 버전은 `outdated`로 표시되며 Install이 교체한다.
- `.\Velour.ps1 -Action Inspect`로 ZIP과 내부 파일 11개를 검증한다. 해시가 다르면 중단하고 체크섬을 바꾸지 않는다. 원본 Install_Velour.bat은 이전 버전과 AI Retouch를 제거하고 여러 버전의 서명 없는 패널 허용 설정을 켜므로 실행하지 않는다.

## 3. 사용자 승인 후 파일 설치

- 개발자 서명이 없는 시험판을 사용한다는 점, 효과 5개와 패널 6개의 복사 위치를 알린다. 해시 일치는 원본과 같은 파일인지 확인하는 용도다. 개발자 인증을 의미하지 않는다.
- 설치에 동의하면 일반 권한 PowerShell에서 아래 명령을 실행한다. Fetch와 Inspect를 따로 하지 않았어도 Install이 input 폴더에 ZIP이 없으면 공개 릴리스에서 받고, ZIP 해시를 먼저 확인한 뒤 Install 단계만 관리자 창으로 다시 실행하고, 그 출력을 같은 창에 보여 준다. 별도 ZIP 또는 Premiere 경로가 있다면 `-Zip`, `-PremiereExe`를 같이 넘긴다. UAC는 사용자가 직접 승인한다. 취소하면 `VELOUR_UAC_CANCELLED`로 멈추고 아무것도 복사하지 않는다.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\Velour.ps1 -Action Install
powershell -NoProfile -ExecutionPolicy Bypass -File .\Velour.ps1 -Action Verify
```

- Windows 기본 실행 정책(Restricted)은 새로 열리는 관리자 창에도 적용된다. 그래서 Install은 관리자 창 한 개에만 `-ExecutionPolicy Bypass`를 주며 영구 실행 정책은 바꾸지 않는다. 일반 창에서 `.\Velour.ps1`이 막히면 사용자에게 알리고 `powershell -NoProfile -ExecutionPolicy Bypass -File .\Velour.ps1 -Action Install`처럼 그 실행에만 적용한다. MachinePolicy 또는 UserPolicy로 지정된 조직 정책은 우회하지 않는다.
- SmartScreen, Windows 보안, Adobe PlayerDebugMode와 영구 실행 정책을 임의로 변경하거나 우회하지 않는다. 조직 정책으로 스크립트 실행이 차단되면 PC 정책상 허용되는 경우에만 파일 탐색기와 기본 제공 해시 검사 기능으로 같은 검사를 수행한다. ZIP 원본과 checksums.json에 있는 11개 파일을 모두 대조하고, 빈 대상에만 복사한다. 기존 설치가 있거나 하나라도 검증할 수 없으면 멈춘다. 파일 복사는 아래 두 곳에만 한다. 이미 있는 패널이나 효과가 다르면 덮어쓰지 않는다.
  - Velour → `%ProgramFiles%\Adobe\Common\Plug-ins\7.0\MediaCore\Velour`
  - panel → `%CommonProgramFiles(x86)%\Adobe\CEP\extensions\kosh.velour`
- 설치 후 일반 권한으로 Verify를 확인한다. 일치하면 파일 설치만 통과다. 패널과 영상 처리는 아래에서 직접 검증한다.
