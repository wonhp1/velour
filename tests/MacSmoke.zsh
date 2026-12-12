#!/bin/zsh -f
emulate -R zsh
set -eu
setopt PIPE_FAIL
repo=${0:A:h:h}
[[ "$(/bin/sh "$repo/setup.sh" Detect)" == OS=macOS* ]] || exit 1
source "$repo/macos/core.zsh"
workspace=$(/usr/bin/mktemp -d /private/tmp/velour-smoke.XXXXXXXX)
trap '/bin/rm -rf -- "$workspace"' EXIT
effect_rel='Common/Plug-ins/7.0/MediaCore/Velour.plugin'
panel_rel='CEP/extensions/kosh.velour'
effect="$workspace/시스템 효과/$effect_rel"
global_panel="$workspace/시스템 패널/$panel_rel"
panel="$workspace/사용자 패널/$panel_rel"
panel_patch=unrecognized
payload="$workspace/원본 테스트"
lib="$workspace/manifest"
mkdir -p "$lib"
# 배포본과 같은 경로에 작은 텍스트만 넣어 시험한다. 실행 파일은 실행하지 않는다.
for kind in effect panel; do
    if [[ "$kind" == effect ]]; then dir="$payload/$effect_rel"; else dir="$payload/$panel_rel"; fi
    while read -r digest item; do
        mkdir -p "$dir/${item:h}"
        print -r -- "test $item" > "$dir/$item"
        print -r -- "$(file_hash "$dir/$item")  $item" >> "$lib/$kind.sha256"
    done < "$repo/macos/$kind.sha256"
done
chmod +x "$payload/$effect_rel/Contents/MacOS/Velour"
install_components "$payload"
marker=$(/usr/bin/stat -f %i "$effect/Contents/MacOS/Velour")
install_components "$payload"
[[ "$marker" == "$(/usr/bin/stat -f %i "$effect/Contents/MacOS/Velour")" ]] || fail '재설치 감지 실패'
print 'custom' > "$panel/jsx/host.jsx"
if ( install_components "$payload" ); then fail '수정본 덮어쓰기 차단 실패'; fi
[[ "$(< "$panel/jsx/host.jsx")" == custom ]] || fail '사용자 파일이 변경됨'
panel_patch=$(file_hash "$panel/jsx/host.jsx")
verify_installed
mkdir -p "$global_panel"
if ( verify_installed ); then fail '중복 패널 감지 실패'; fi
rmdir "$global_panel"
ln -s "$panel" "$global_panel"
if ( verify_installed ); then fail '연결된 경로 감지 실패'; fi
print 'not a disk' > "$workspace/invalid.dmg"
if /bin/sh "$repo/setup.sh" Inspect "$workspace/invalid.dmg"; then fail '다른 DMG를 허용함'; fi
print 'PASS macOS detection, installation, repeat, changes, duplicate, symlink, invalid image'
