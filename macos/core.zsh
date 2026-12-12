# 설치된 파일과 압축을 푼 파일에 같은 검증 규칙을 적용한다.
fail() { print -u2 -r -- "$*"; exit 1; }

panel_patch=c96c9c91496c19e48a96bd925216fbfe7da2b276df5da0f3507837f798edb516
korean_host="$lib/korean/host.jsx"

file_hash() {
    local digest
    digest=$(/usr/bin/shasum -a 256 < "$1") || return 1
    print -r -- "${digest%% *}"
}

check_korean_host() {
    [[ -f "$korean_host" && ! -L "$korean_host" && "$(file_hash "$korean_host")" == "$panel_patch" ]] ||
        fail '맥 한글 호환 파일이 없거나 다릅니다. 저장소에서 수정본을 다시 받으세요.'
}

check_dmg() {
    [[ -f "$1" && ! -L "$1" ]] || fail 'Mac용 Velour 1.2.0 DMG 원본을 찾을 수 없습니다.'
    [[ "$(file_hash "$1")" == "$dmg_hash" ]] || fail 'DMG의 SHA-256이 다릅니다. 설치를 중단했습니다.'
}

# 시스템 설치 경로가 외부 폴더를 가리키지 않도록 상위 경로까지 점검한다.
safe_destination() {
    local p=$1
    [[ "$p" == /* && "$p" != */../* ]] || return 1
    while [[ "$p" != / ]]; do
        [[ ! -L "$p" ]] || return 1
        p=${p:h}
    done
}

tree_matches() {
    local folder=$1 part=$2 permit_patch=${3:-no}
    local entry digest name expected
    local -a all
    local -i count=0
    [[ -d "$folder" && ! -L "$folder" ]] || return 1
    all=("$folder"/**/*(ND))
    for entry in "${all[@]}"; do
        [[ ! -L "$entry" ]] || return 1
        if [[ ! -d "$entry" ]]; then
            [[ -f "$entry" ]] || return 1
            [[ "${entry:t}" == .DS_Store ]] || (( ++count ))
        fi
    done
    [[ "$part" != effect || -x "$folder/Contents/MacOS/Velour" ]] || return 1
    local -i n=0
    while read -r digest name; do
        [[ -n "$digest" && -n "$name" && "$name" != /* && "$name" != *..* ]] || return 1
        [[ -f "$folder/$name" ]] || return 1
        expected=$digest
        if [[ "$part" == panel && "$permit_patch" == yes && "$name" == jsx/host.jsx ]]; then
            expected=$panel_patch
        fi
        [[ "$(file_hash "$folder/$name")" == "$expected" ]] || return 1
        (( ++n ))
    done < "$lib/$part.sha256"
    (( n == count )) || return 1
    [[ ( "$part" == effect && "$n" == 8 ) || ( "$part" == panel && "$n" == 6 ) ]]
}

component_state() {
    local dir=$1 part=$2
    if ! safe_destination "$dir"; then print conflict
    elif [[ ! -e "$dir" ]]; then print missing
    elif tree_matches "$dir" "$part"; then print match
    elif [[ "$part" == panel ]] && tree_matches "$dir" panel yes; then print known-patch
    else print conflict
    fi
}

read_installed() {
    effect_state=$(component_state "$effect" effect)
    panel_state=$(component_state "$panel" panel)
    other_state=$(component_state "$global_panel" panel)
    if [[ "$other_state" != missing ]]; then
        if [[ "$panel_state" != missing ]]; then
            panel_state=duplicate
        else
            panel_state=$other_state
        fi
    fi
    print -r -- "Velour.plugin=$effect_state   kosh.velour=$panel_state"
}

check_conflicts() {
    [[ "$effect_state" != conflict && "$panel_state" != conflict && "$panel_state" != duplicate ]] ||
        fail '다른 버전, 중복 패널 또는 경로 충돌이 있습니다. 기존 파일을 보존합니다.'
}

verify_installed() {
    read_installed
    check_conflicts
    [[ "$effect_state" == match && ( "$panel_state" == match || "$panel_state" == known-patch ) ]] ||
        fail '효과 또는 패널 파일이 없습니다.'
    if [[ "$panel_state" == known-patch ]]; then
        print '맥 한글 호환 패널의 파일이 일치합니다.'
    else
        print '배포본의 원본 패널입니다. 한글 호환 수정이 필요하면 앱을 종료한 뒤 sh setup.sh PatchKorean을 사용하세요.'
    fi
    print '파일 검증 완료. Premiere의 효과와 패널은 앱에서 확인하세요.'
}

# 기존 설치는 사용자가 패널 업그레이드를 요청한 경우에만 처리한다.
update_korean_panel() {
    local target="$panel" backup stage
    local -a elevate
    elevate=()
    verify_installed
    [[ "$panel_state" != known-patch ]] || return 0
    check_korean_host
    [[ "$other_state" == missing ]] || target="$global_panel"
    tree_matches "$target" panel || fail '원본 패널과 일치하지 않습니다.'
    if [[ ! -w "$target/jsx" ]]; then
        [[ "$target" == '/Library/Application Support/Adobe/CEP/extensions/kosh.velour' ]] ||
            fail '사용자 패널에 쓰기 권한이 없습니다.'
        print '시스템 패널의 host.jsx 교체에 관리자 인증이 필요합니다.'
        elevate=(/usr/bin/sudo)
    fi
    safe_destination "$backup_root" || fail '백업 위치에 연결된 폴더가 있습니다.'
    /bin/mkdir -p "$backup_root"
    backup=$(/usr/bin/mktemp -d "$backup_root/Velour-1.2.0.XXXXXXXX")
    /bin/cp -p "$target/jsx/host.jsx" "$backup/host.jsx"
    [[ "$(file_hash "$backup/host.jsx")" == "$(/usr/bin/awk '$2 == "jsx/host.jsx" { print $1 }' "$lib/panel.sha256")" ]] ||
        fail '원본 백업 검증에 실패했습니다. 패널을 바꾸지 않았습니다.'
    print -r -- "원본 백업 / $backup/host.jsx"
    # 패널과 같은 볼륨에 준비하고 원본을 다시 대조한 후 한 파일만 교체한다.
    stage=$("${elevate[@]}" /usr/bin/mktemp -d "$target/jsx/.velour-ko.XXXXXXXX")
    if (( ${#elevate} )); then "${elevate[@]}" /bin/chmod 711 "$stage"; fi
    "${elevate[@]}" /usr/bin/install -m 644 "$korean_host" "$stage/host.jsx"
    [[ "$(file_hash "$stage/host.jsx")" == "$panel_patch" ]] || fail "호환 파일 복사 실패. $stage"
    safe_destination "$target/jsx/host.jsx" && /usr/bin/cmp -s "$backup/host.jsx" "$target/jsx/host.jsx" ||
        fail "기존 패널이 변경되어 중단했습니다. $stage"
    "${elevate[@]}" /bin/mv -f "$stage/host.jsx" "$target/jsx/host.jsx"
    "${elevate[@]}" /bin/rmdir "$stage"
    verify_installed
    [[ "$panel_state" == known-patch ]] || fail "호환 파일을 확인하세요. 원본은 $backup/host.jsx 에 있습니다."
}

# 같은 파일 시스템의 새 임시 폴더에서 검증하고, 빈 대상에만 이동한다.
copy_new_component() {
    local src=$1 target=$2 part=$3 parent=${2:h} stage probe patched=no
    local -a elevate
    elevate=()
    safe_destination "$target" || fail "연결 경로입니다. $target"
    [[ ! -e "$target" && ! -L "$target" ]] || fail "기존 파일을 보존합니다. $target"
    tree_matches "$src" "$part" || fail "복사 전 파일 불일치. $part"
    probe=$parent
    while [[ ! -e "$probe" ]]; do probe=${probe:h}; done
    if [[ ! -w "$probe" ]]; then
        [[ "$part" == effect && "$target" == '/Library/Application Support/Adobe/Common/Plug-ins/7.0/MediaCore/Velour.plugin' ]] ||
            fail "이 폴더에 쓸 권한이 없습니다. $parent"
        print '시스템 효과 폴더에만 관리자 권한을 사용합니다. 인증은 시스템에서 직접 하세요.'
        elevate=(/usr/bin/sudo)
    fi
    "${elevate[@]}" /bin/mkdir -p "$parent"
    stage=$("${elevate[@]}" /usr/bin/mktemp -d "$parent/.velour-stage.XXXXXXXX")
    # 관리자 소유 임시 폴더에서도 일반 사용자 권한으로 SHA-256을 다시 확인한다.
    if (( ${#elevate} )); then
        "${elevate[@]}" /bin/chmod 711 "$stage"
    fi
    "${elevate[@]}" /usr/bin/ditto "$src" "$stage/payload"
    tree_matches "$stage/payload" "$part" || fail "임시 복사본이 다릅니다. $stage"
    if [[ "$part" == panel ]]; then
        # 원본 DMG와 추출한 원본은 그대로 두고 새 설치용 임시 사본만 수정한다.
        /usr/bin/install -m 644 "$korean_host" "$stage/payload/jsx/host.jsx"
        tree_matches "$stage/payload" panel yes || fail "한글 호환 패널 검증 실패. $stage"
        patched=yes
    fi
    safe_destination "$target" && [[ ! -e "$target" && ! -L "$target" ]] ||
        fail "대상 경로가 변경되어 중단했습니다. $stage"
    "${elevate[@]}" /bin/mv -n "$stage/payload" "$target"
    "${elevate[@]}" /bin/rmdir "$stage"
    tree_matches "$target" "$part" "$patched" || fail "설치 후 검증 실패. $part"
}

install_components() {
    local payload=$1 source_effect="$1/$effect_rel" source_panel="$1/$panel_rel"
    tree_matches "$source_effect" effect && tree_matches "$source_panel" panel ||
        fail '원본 구성 파일이 일치하지 않습니다.'
    read_installed
    check_conflicts
    if [[ "$panel_state" == missing ]]; then check_korean_host; fi
    if [[ "$effect_state" == missing ]]; then copy_new_component "$source_effect" "$effect" effect; fi
    if [[ "$panel_state" == missing ]]; then copy_new_component "$source_panel" "$panel" panel; fi
    verify_installed
}
