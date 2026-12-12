#!/bin/zsh -f
emulate -R zsh
set -eu
setopt PIPE_FAIL
repo=${0:A:h:h}
[[ "$(/bin/sh "$repo/setup.sh" Detect)" == OS=macOS* ]] || exit 1
lib="$repo/macos"
source "$lib/core.zsh"
workspace=$(/usr/bin/mktemp -d /private/tmp/velour-smoke.XXXXXXXX)
trap '/bin/rm -rf -- "$workspace"' EXIT
effect_rel='Common/Plug-ins/7.0/MediaCore/Velour.plugin'
panel_rel='CEP/extensions/kosh.velour'
effect="$workspace/시스템 효과/$effect_rel"
global_panel="$workspace/시스템 패널/$panel_rel"
panel="$workspace/사용자 패널/$panel_rel"
backup_root="$workspace/원본 백업"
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
valid_host=$korean_host
korean_host="$payload/$panel_rel/jsx/host.jsx"
if ( install_components "$payload" ); then fail '다른 한글 호환 파일을 허용함'; fi
[[ ! -e "$effect" && ! -e "$panel" ]] || fail '검증 전에 파일을 설치함'
korean_host=$valid_host
install_components "$payload"
[[ "$panel_state" == known-patch ]] || fail '신규 설치에 호환 패널이 빠짐'
cmp "$panel/jsx/host.jsx" "$korean_host"
tree_matches "$payload/$panel_rel" panel || fail '추출한 원본이 바뀜'
marker=$(/usr/bin/stat -f %i "$effect/Contents/MacOS/Velour")
install_components "$payload"
[[ "$marker" == "$(/usr/bin/stat -f %i "$effect/Contents/MacOS/Velour")" ]] || fail '재설치 감지 실패'
update_korean_panel
[[ ! -e "$backup_root" ]] || fail '이미 수정된 패널을 다시 변경함'
cp "$payload/$panel_rel/jsx/host.jsx" "$panel/jsx/host.jsx"
install_components "$payload"
[[ "$panel_state" == match ]] || fail '기존 원본을 승인 없이 변경함'
update_korean_panel
cmp "$panel/jsx/host.jsx" "$korean_host"
update_korean_panel
backups=("$backup_root"/*/host.jsx(N))
[[ ${#backups} == 1 ]] || fail '백업 개수가 다름'
cmp "$backups[1]" "$payload/$panel_rel/jsx/host.jsx"
mkdir -p "${global_panel:h}"
mv "$panel" "$global_panel"
cp "$payload/$panel_rel/jsx/host.jsx" "$global_panel/jsx/host.jsx"
update_korean_panel
cmp "$global_panel/jsx/host.jsx" "$korean_host"
[[ ! -e "$panel" ]] || fail '시스템 패널과 중복 설치함'
mv "$global_panel" "$panel"
print 'custom' > "$panel/jsx/host.jsx"
if ( install_components "$payload" ); then fail '수정본 덮어쓰기 차단 실패'; fi
if ( update_korean_panel ); then fail '임의로 수정한 패널을 교체함'; fi
[[ "$(< "$panel/jsx/host.jsx")" == custom ]] || fail '사용자 파일이 변경됨'
cp "$korean_host" "$panel/jsx/host.jsx"
verify_installed
mkdir -p "$global_panel"
if ( verify_installed ); then fail '중복 패널 감지 실패'; fi
rmdir "$global_panel"
ln -s "$panel" "$global_panel"
if ( verify_installed ); then fail '연결된 경로 감지 실패'; fi
print 'not a disk' > "$workspace/invalid.dmg"
if /bin/sh "$repo/setup.sh" Inspect "$workspace/invalid.dmg"; then fail '다른 DMG를 허용함'; fi
print 'PASS macOS detection, Korean patch, backup, repeat, conflicts, duplicate, symlink, invalid image'
