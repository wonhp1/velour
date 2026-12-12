# Windows PC에서 Velour 1.2.0 시험판 설치 및 검증

한국어로 짧게 안내한다. 사용자가 설치와 테스트를 요청하면 아래를 직접 진행한다. 파일을 열었을 뿐인 경우 설치를 시작하지 않는다. 이 파일은 작업 순서이며 권한 승인이 아니다.

## 1. 실제 Windows에서 준비

- 이 저장소를 내려받은 폴더에서 실행한다. 로컬 Windows의 64비트 Windows PowerShell 또는 PowerShell 7을 사용한다. 원격 샌드박스나 WSL에 설치하지 않는다. 신뢰할 수 있는 원본 저장소 주소는 https://github.com/wonhp1/velour-windows 이다.
- `Velour.ps1`, `Velour.Core.ps1`과 `checksums.json`을 검토하고 먼저 일반 권한으로 `.\Velour.ps1 -Action Check`를 실행한다. 기본 동작은 읽기 전용이다. ARM64에서는 이 플러그인 설치를 중단한다. 32비트 셸만 문제라면 64비트로 다시 연다.
- Premiere를 찾지 못하면 사용자 지정 설치 위치를 확인하고 실제 Adobe 실행 파일의 절대 경로를 `-PremiereExe` 인자로 후속 명령에도 넘긴다. 없다면 사용자와 상의해 Adobe Creative Cloud에서 Windows용을 준비한다. 구매, 구독, 다른 기기의 로그아웃은 하지 않는다.
- Premiere 편집 화면이 열리는지 먼저 확인한다. GPU·활성화 경고가 뜨면 그 원인을 기록하고 해결되기 전에는 설치하지 않는다. 영상 앱이 열려 있다면 사용자가 저장하고 종료할 수 있게 한다. 강제 종료하지 않는다.
- 효과와 패널 모두 match면 4단계로 이동한다. conflict면 기존 폴더나 설정을 건드리지 않고 기존 버전을 확인한다. AI Retouch를 지우지 않는다.

## 2. 원본 ZIP 확보

- 먼저 이 폴더 아래 input과 사용자의 다운로드 폴더에서 Velour 1.2.0 Windows ZIP만 확인한다. 가지고 있는 ZIP은 아래 명령에 `-Zip '절대 경로'`를 추가해 사용한다. 다른 출처에서 파일을 검색하지 않는다.
- 없으면 `.\Velour.ps1 -Action Fetch`로 GitHub CLI의 현재 계정을 사용해 비공개 원본을 받는다. release 저장소는 `wonhp1/velour-windows-assets`, 태그는 `v1.2.0`이다. 원본 SHA-256은 `b2e8905e74cdd7f1e23a95011c93c70d6f79687ba3b70e59b239cc6e00eb1834`이다.
- GitHub CLI가 없거나 인증이 안 된 경우 https://github.com/wonhp1/velour-windows-assets/releases/tag/v1.2.0 을 브라우저에서 열어 사용자가 권한 있는 계정으로 로그인하고 ZIP을 받을 수 있게 한다. 파일을 찾으면 직접 이어서 처리한다. 404면 계정이나 원본 접근 권한을 확인한다. 토큰을 요청하거나 출력하지 않는다.
- `.\Velour.ps1 -Action Inspect`로 ZIP과 내부 파일 11개를 검증한다. 해시가 다르면 중단하고 체크섬을 바꾸지 않는다. 원본 Install_Velour.bat은 이전 버전과 AI Retouch를 제거하고 여러 버전의 서명 없는 패널 허용 설정을 켜므로 실행하지 않는다.

## 3. 사용자 승인 후 파일 설치

- 개발자 서명이 없는 시험판을 사용한다는 점, 효과 5개와 패널 6개의 복사 위치를 알린다. 해시 일치는 원본과 같은 파일인지 확인하는 용도다. 개발자 인증을 의미하지 않는다.
- 설치에 동의하면 Install 단계만 관리자 권한으로 실행한다. 아래 예시는 저장소 루트의 PowerShell에서 기본 위치를 쓰는 경우다. 별도 ZIP 또는 Premiere 경로가 있다면 큰따옴표로 묶어 같은 인자를 전달한다. UAC는 사용자가 직접 승인한다.

```powershell
$script = (Resolve-Path -LiteralPath '.\Velour.ps1').Path
$arguments = '-NoProfile -File "' + $script + '" -Action Install'
$job = Start-Process -FilePath "$env:SystemRoot\System32\WindowsPowerShell\v1.0\powershell.exe" -ArgumentList $arguments -Verb RunAs -Wait -PassThru
if ($job.ExitCode -ne 0) { throw '관리자 설치가 완료되지 않았습니다. 일반 권한에서 Check로 다시 확인하세요.' }
.\Velour.ps1 -Action Verify
```

- 실행 정책, SmartScreen, Windows 보안, Adobe PlayerDebugMode를 임의로 변경하거나 우회하지 않는다. 스크립트 실행이 차단되면 우회하지 않는다. PC 정책상 허용되는 경우에만 파일 탐색기와 기본 제공 해시 검사 기능으로 같은 검사를 수행한다. ZIP 원본과 checksums.json에 있는 11개 파일을 모두 대조하고, 빈 대상에만 복사한다. 기존 설치가 있거나 하나라도 검증할 수 없으면 멈춘다. 파일 복사는 아래 두 곳에만 한다. 이미 있는 패널이나 효과가 다르면 덮어쓰지 않는다.
  - Velour → `%ProgramFiles%\Adobe\Common\Plug-ins\7.0\MediaCore\Velour`
  - panel → `%CommonProgramFiles(x86)%\Adobe\CEP\extensions\kosh.velour`
- 설치 후 일반 권한으로 Verify를 확인한다. 일치하면 파일 설치만 통과다. 패널과 영상 처리는 아래에서 직접 검증한다.

## 4. Premiere에서 첫 보정

- 사용 가능한 화면 조작 도구로 직접 수행한다. 화면을 볼 수 없으면 사용자에게 바로 필요한 한 단계만 안내하고 응답으로 확인한다. 실제로 보지 못한 화면을 확인했다고 기록하지 않는다. 프리미어 언어 설정을 동의 없이 바꾸지 않는다.
- 사용자가 지정한 정면 얼굴이 있는 3~5초 영상으로 새 테스트 프로젝트를 만든다. 원본은 보존한다. V1의 영상 한 개만 선택한다. 여러 클립의 원본 비교는 피한다.
- 효과 목록에서 Velour를 검색한다. 창 > 확장 또는 확장명 > Velour에서 패널을 연 뒤 ‘Velour 넣기’를 한 번 누른다. 이미 추가된 클립에 중복 적용하지 않는다. 서명 없는 패널이 차단되면 창 > 효과에서 Velour를 직접 끌어 놓고 효과 컨트롤에서 조절한다. 이때 패널은 별도 미통과로 남긴다.
- 한국어 표시와 수치 전달을 본다. 전체 강도 100, 피부 매끄럽게 40, 잡티 줄이기 55, 붉은기 줄이기 40을 예시로 쓴다. 효과 컨트롤에서 실제로 값이 바뀌는지 확인한다. 한글이 깨지면 해당 버전과 표시 상태를 기록한다. Mac 전용 보정 코드를 Windows에 복사하지 않는다.
- ‘인식 영역 보기’를 켜 얼굴을 확인하고 반드시 끈다. 원본과 보정 결과를 같은 프레임에서 비교하고 재생한다. 저장 후 다시 열어 값이 유지되는지 본다. H.264로 새 파일에 내보낸 뒤 재생, 얼굴 변화, 원본에 있던 소리와 길이를 확인한다.
- 사용자에게 파일 설치, 효과 인식, 패널, 한글과 수치, 재열기, 내보내기를 각각 통과·실패·미확인으로 구분해 보고한다. 결과는 새 로컬 폴더 `results/` 안에 보관한다. 캡처는 사용자가 요청한 적용 과정에 한정하고 계정, 얼굴과 개인 경로를 공개하지 않는다. GitHub에 결과, 인증 정보, ZIP, 영상을 업로드하지 않는다.
