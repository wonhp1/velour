#!/bin/sh
# Claude Code가 사용하는 로컬 셸에서 먼저 운영체제를 확인한다.
set -eu
here=$(CDPATH='' cd -P "$(dirname "$0")" && pwd)
case "$(uname -s)" in
  Darwin)
    exec /bin/zsh -f "$here/macos/velour.zsh" "$@"
    ;;
  MINGW*|MSYS*|CYGWIN*)
    if ! command -v powershell.exe >/dev/null 2>&1; then
      echo 'Windows용 64비트 PowerShell에서 Velour.ps1을 실행하세요.' >&2
      exit 2
    fi
    script=$(cygpath -w "$here/Velour.ps1")
    action=${1:-Check}
    if [ "$#" -gt 0 ]; then shift; fi
    exec powershell.exe -NoProfile -File "$script" -Action "$action" "$@"
    ;;
  Linux*)
    echo 'Linux와 WSL에는 설치할 수 없습니다. Premiere가 있는 컴퓨터의 로컬 코드 모드로 여세요.' >&2
    exit 2
    ;;
  *)
    echo '지원하는 환경은 macOS와 Windows x64입니다.' >&2
    exit 2
    ;;
esac
