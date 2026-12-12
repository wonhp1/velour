#!/bin/zsh -f
emulate -R zsh
set -eu
setopt PIPE_FAIL
export PATH=/usr/bin:/bin:/usr/sbin:/sbin
lib=${0:A:h}
repo=${lib:h}
source "$lib/core.zsh"
action=${1:-Check}
[[ "$#" -le 2 ]] || fail '사용법: sh setup.sh Detect|Check|Fetch|Inspect|Install|Verify|PatchKorean [DMG]'
case "$action" in
    Detect|Check|Fetch|Inspect|Install|Verify) ;;
    PatchKorean) [[ "$#" == 1 ]] || fail 'PatchKorean에는 파일 경로를 지정하지 않습니다.' ;;
    *) fail '지원하지 않는 명령입니다. Detect, Check, Fetch, Inspect, Install, Verify, PatchKorean 중에서 고르세요.' ;;
esac
[[ $(/usr/bin/uname -s) == Darwin ]] || fail '이 스크립트는 Mac 전용입니다.'
arch=$(/usr/bin/uname -m)
if [[ "$(/usr/sbin/sysctl -in hw.optional.arm64 2>/dev/null || true)" == 1 ]]; then arch=arm64; fi
version=$(/usr/bin/sw_vers -productVersion)
print -r -- "OS=macOS CPU=$arch macOS=$version"
[[ "$arch" == arm64 || "$arch" == x86_64 ]] || fail '지원하지 않는 Mac CPU입니다.'
(( ${version%%.*} >= 12 )) || fail 'macOS 12 이상이 필요합니다.'
[[ "$action" != Detect ]] || exit 0

dmg_hash=ffd1d87c791dd6bb5c9e0a48bde1cc1c8fd7a44918c3550babc909a3d47aad79
backup_root="$HOME/Library/Application Support/VelourPanelBackups"
dmg_name=Velour_1.2.0.dmg
dmg_url="https://github.com/wonhp1/velour-windows/releases/download/v1.2.0-mac/$dmg_name"
effect_rel='Common/Plug-ins/7.0/MediaCore/Velour.plugin'
panel_rel='CEP/extensions/kosh.velour'
effect="/Library/Application Support/Adobe/$effect_rel"
global_panel="/Library/Application Support/Adobe/$panel_rel"
panel="$HOME/Library/Application Support/Adobe/$panel_rel"
dmg=${2:-}
if [[ -n "$dmg" ]]; then dmg=${dmg:a}; fi

check_premiere() {
    local app info bundle ver
    local -a candidates
    candidates=(/Applications/Adobe\ Premiere*/*.app(N/) /Applications/Adobe\ Premiere*.app(N/)
        "$HOME"/Applications/Adobe\ Premiere*/*.app(N/) "$HOME"/Applications/Adobe\ Premiere*.app(N/))
    if [[ -n "${VELOUR_PREMIERE_APP:-}" ]]; then candidates=("$VELOUR_PREMIERE_APP"); fi
    for app in "${candidates[@]}"; do
        info="$app/Contents/Info.plist"
        [[ -f "$info" ]] || continue
        bundle=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$info" 2>/dev/null) || continue
        [[ "$bundle" == com.adobe.PremierePro* ]] || continue
        ver=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$info" 2>/dev/null) || continue
        [[ "${ver%%.*}" == <-> ]] || continue
        if (( ${ver%%.*} >= 22 )); then
            print -r -- "Premiere $ver / $app"
            return 0
        fi
    done
    fail 'Premiere Pro 2022 이상을 찾지 못했습니다. 사용자 지정 경로는 VELOUR_PREMIERE_APP으로 지정하세요.'
}

video_app_open() {
    /usr/bin/pgrep -f '/Adobe (Premiere|Media Encoder|After Effects)[^/]*\.app/Contents/MacOS/(Adobe Premiere|Adobe Media Encoder|After Effects)' >/dev/null
}

if [[ "$action" == PatchKorean ]]; then
    check_premiere
    (( EUID != 0 )) || fail '기본 사용자로 실행하세요.'
    read_installed
    check_conflicts
    if [[ "$panel_state" == known-patch && "$effect_state" == match ]]; then
        print '이미 맥 한글 호환 수정본입니다. 변경하지 않습니다.'
        exit 0
    fi
    video_app_open && fail '먼저 Adobe 영상 앱에서 작업을 저장하고 앱을 종료하세요.'
    update_korean_panel
    exit 0
fi

if [[ "$action" == Check || "$action" == Install || "$action" == Verify ]]; then
    check_premiere
    if [[ "$action" == Verify ]]; then verify_installed; exit 0; fi
    read_installed
    check_conflicts
    if [[ "$effect_state" == match && "$panel_state" != missing ]]; then
        print '이미 설치되어 있습니다. 다시 설치하지 않습니다.'
        if [[ "$panel_state" == match ]]; then
            print '배포본의 원본 패널입니다. 한글 호환 수정은 sh setup.sh PatchKorean으로 별도 적용할 수 있습니다.'
        fi
        exit 0
    fi
    if video_app_open; then
        print '설치하기 전에 Adobe 영상 앱에서 작업을 저장하고 직접 종료하세요.'
        [[ "$action" == Check ]] || exit 1
    fi
    [[ "$action" != Check ]] || exit 0
    (( EUID != 0 )) || fail '전체 스크립트를 sudo로 실행하지 마세요. 필요한 파일만 관리자 승인을 받습니다.'
fi

tempdir=''
mounted=0
cleanup() {
    if (( mounted )); then
        /usr/sbin/diskutil eject "$tempdir/mount" >/dev/null || {
            print -u2 -r -- "디스크를 추출하지 못해 임시 폴더를 보존했습니다. $tempdir"
            return
        }
    fi
    if [[ -n "$tempdir" && -d "$tempdir" && ! -L "$tempdir" && "${tempdir:t}" == velour.???????? ]]; then
        /bin/rm -rf -- "$tempdir"
    fi
}
trap cleanup EXIT
trap 'exit 130' INT TERM HUP

if [[ -z "$dmg" ]]; then
    for candidate in "$repo/input/$dmg_name" "$HOME/Downloads/$dmg_name" "$repo/$dmg_name"; do
        if [[ -e "$candidate" ]]; then dmg=$candidate; break; fi
    done
fi
if [[ -z "$dmg" && "$action" == Fetch ]]; then
    dir="$repo/input"
    [[ ! -L "$dir" ]] || fail 'input 폴더가 다른 경로를 가리킵니다.'
    /bin/mkdir -p "$dir"
    tempdir=$(/usr/bin/mktemp -d "$dir/velour.XXXXXXXX")
    /usr/bin/curl --fail --location --silent --show-error --proto '=https' --proto-redir '=https' \
        --retry 2 --max-time 180 --output "$tempdir/$dmg_name" "$dmg_url"
    check_dmg "$tempdir/$dmg_name"
    dmg="$dir/$dmg_name"
    /bin/mv -n "$tempdir/$dmg_name" "$dmg"
fi
[[ -n "$dmg" ]] || fail '먼저 Fetch를 실행하거나 원본 DMG를 지정하세요.'
check_dmg "$dmg"
print -r -- "DMG SHA-256 일치 / $dmg"
if [[ "$action" == Fetch ]]; then exit 0; fi
check_korean_host
print '맥 한글 호환 파일 SHA-256 일치'

tempdir=$(/usr/bin/mktemp -d "${TMPDIR:-/private/tmp}/velour.XXXXXXXX")
/bin/cp "$dmg" "$tempdir/source.dmg"
check_dmg "$tempdir/source.dmg"
# macOS 26의 diskutil은 마운트 지점이 미리 존재해야 한다.
/bin/mkdir "$tempdir/mount"
if /usr/sbin/diskutil image attach -help 2>&1 | /usr/bin/grep -- '--mountPoint' >/dev/null; then
    /usr/sbin/diskutil image attach --readOnly --nobrowse --mountPoint "$tempdir/mount" "$tempdir/source.dmg" >/dev/null
else
    /usr/bin/hdiutil attach "$tempdir/source.dmg" -mountpoint "$tempdir/mount" -readonly -nobrowse -noautoopen >/dev/null
fi
mounted=1
/usr/sbin/pkgutil --expand-full "$tempdir/mount/Velour 설치.pkg" "$tempdir/package"
/usr/sbin/diskutil eject "$tempdir/mount" >/dev/null
mounted=0
payload="$tempdir/package/velour.pkg/Payload/Library/Application Support/Adobe"
tree_matches "$payload/$effect_rel" effect && tree_matches "$payload/$panel_rel" panel ||
    fail '효과 또는 패널의 구성 파일이 다릅니다.'
print '효과 8개와 패널 6개 파일 일치. 패키지의 설치 및 삭제 스크립트는 실행하지 않았습니다.'
if [[ "$action" == Install ]]; then
    video_app_open && fail 'Adobe 영상 앱을 종료한 뒤 다시 시도하세요.'
    install_components "$payload"
fi
