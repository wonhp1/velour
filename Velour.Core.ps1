# Windows PowerShell 5.1 / PowerShell 7
function Test-VelourX64([string]$NativeArch, [bool]$Process64) {
    return ($NativeArch -eq 'AMD64' -and $Process64)
}

function Assert-VelourZip([string]$File, $Manifest) {
    if (!(Test-Path -LiteralPath $File -PathType Leaf)) { throw '원본 ZIP이 필요합니다.' }
    if ((Get-FileHash -LiteralPath $File -Algorithm SHA256).Hash -ne $Manifest.zip) {
        throw 'ZIP의 SHA-256이 다릅니다. 압축을 풀거나 설치하지 않았습니다.'
    }
}

function Test-VelourLink($Entry) {
    # OneDrive 동기화 폴더(바탕 화면, 문서)도 ReparsePoint 속성을 갖지만 다른 위치로 연결되지 않는다.
    # 실제로 다른 경로를 가리키는 접합점과 심볼릭 링크만 막는다.
    if (!($Entry.Attributes -band [IO.FileAttributes]::ReparsePoint)) { return $false }
    return ($Entry.LinkType -in @('Junction','SymbolicLink'))
}

function Assert-VelourPath([string]$Path) {
    # 접합점이나 심볼릭 링크를 통해 다른 폴더에 기록하지 않는다.
    $cursor = [IO.Path]::GetFullPath($Path)
    while ($cursor) {
        if (Test-Path -LiteralPath $cursor) {
            $entry = Get-Item -LiteralPath $cursor -Force
            if (Test-VelourLink $entry) {
                throw "연결된 경로는 지원하지 않습니다. $cursor"
            }
        }
        $cursor = [IO.Path]::GetDirectoryName($cursor)
    }
}

function Get-VelourState([string]$Directory, [string]$Part, $Manifest) {
    Assert-VelourPath $Directory
    if (!(Test-Path -LiteralPath $Directory)) { return 'missing' }
    if (!(Test-Path -LiteralPath $Directory -PathType Container)) { return 'conflict' }
    $list = @($Manifest.files.PSObject.Properties | Where-Object { $_.Name.StartsWith("$Part/") })
    if (!$list.Count) { throw "목록에 없는 구성 요소입니다. $Part" }
    foreach ($item in $list) {
        $relative = $item.Name.Substring($Part.Length+1)
        $path = Join-Path $Directory $relative
        Assert-VelourPath $path
        if (!(Test-Path -LiteralPath $path -PathType Leaf)) { return 'conflict' }
        if ((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ne $item.Value) { return 'conflict' }
    }
    # 예상하지 않은 파일도 기존 사용자의 수정으로 간주한다.
    $pending = [Collections.Generic.Stack[string]]::new()
    $pending.Push($Directory)
    $count = 0
    while ($pending.Count -gt 0) {
        foreach ($entry in Get-ChildItem -LiteralPath ($pending.Pop()) -Force) {
            if (Test-VelourLink $entry) { return 'conflict' }
            if ($entry.PSIsContainer) { $pending.Push($entry.FullName) } else { $count++ }
        }
    }
    if ($count -ne $list.Count) { return 'conflict' }
    return 'match'
}

function Get-VelourAnsiCodePage {
    # Premiere는 Windows에서 효과 매개변수 이름을 시스템 ANSI 코드 페이지로 읽는다.
    $nls = Get-ItemProperty -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\Nls\CodePage' -ErrorAction SilentlyContinue
    if ($nls -and $nls.PSObject.Properties['ACP']) { return [string]$nls.ACP }
    return [string][Text.Encoding]::Default.CodePage
}

function Resolve-VelourNameEncoding([string]$Requested, [string]$AnsiCodePage) {
    if ($Requested -and $Requested -ne 'Auto') { return $Requested }
    if ($AnsiCodePage -eq '949') { return 'CP949' }
    return 'UTF8'
}

function Test-VelourHasCp949($Manifest) {
    return [bool]$Manifest.PSObject.Properties['cp949']
}

function Get-VelourTargetManifest($Manifest, [string]$NameEncoding) {
    # 원본(UTF-8 이름)과 한국어 Windows용(CP949 이름)은 Velour.aex 해시만 다르다.
    $copy = $Manifest | ConvertTo-Json -Depth 6 | ConvertFrom-Json
    if ($NameEncoding -eq 'CP949') {
        if (!(Test-VelourHasCp949 $Manifest)) { throw 'CP949 변환 정보가 checksums.json에 없습니다.' }
        $copy.files.($Manifest.cp949.file) = $Manifest.cp949.sha256
    }
    return $copy
}

function Get-VelourCp949 {
    if ($PSVersionTable.PSEdition -eq 'Core') {
        [Text.Encoding]::RegisterProvider([Text.CodePagesEncodingProvider]::Instance)
    }
    return [Text.Encoding]::GetEncoding(949, [Text.EncoderFallback]::ExceptionFallback, [Text.DecoderFallback]::ExceptionFallback)
}

function Convert-VelourNamesToCp949([string]$File, $Spec) {
    # 지정한 구간의 NUL로 끝나는 UTF-8 문자열만 CP949로 바꾸고 남는 자리는 NUL로 채운다.
    # 파일 크기와 다른 바이트는 그대로이므로 결과 해시를 checksums.json과 대조할 수 있다.
    $bytes = [IO.File]::ReadAllBytes($File)
    $start = [Convert]::ToInt32($Spec.start, 16)
    $end = [Convert]::ToInt32($Spec.end, 16)
    if ($start -lt 1 -or $end -gt $bytes.Length -or $start -ge $end -or $bytes[$start - 1] -ne 0) {
        throw '한국어 이름 구간이 예상과 다릅니다.'
    }
    $utf8 = New-Object Text.UTF8Encoding($false, $true)
    $cp949 = Get-VelourCp949
    $count = 0
    $i = $start
    while ($i -lt $end) {
        if ($bytes[$i] -eq 0) { $i++; continue }
        $j = $i
        while ($j -lt $bytes.Length -and $bytes[$j] -ne 0) { $j++ }
        $length = $j - $i
        $wide = $false
        for ($k = $i; $k -lt $j; $k++) { if ($bytes[$k] -ge 0x80) { $wide = $true; break } }
        if ($wide) {
            $converted = $cp949.GetBytes($utf8.GetString($bytes, $i, $length))
            if ($converted.Length -gt $length) { throw '변환한 이름이 원래 자리보다 깁니다.' }
            [Array]::Copy($converted, 0, $bytes, $i, $converted.Length)
            for ($k = $i + $converted.Length; $k -lt $j; $k++) { $bytes[$k] = 0 }
            $count++
        }
        $i = $j
    }
    [IO.File]::WriteAllBytes($File, $bytes)
    return $count
}

function Expand-VelourPackage([string]$Zip, [string]$Workspace, $Manifest, $Target) {
    if (Test-Path -LiteralPath $Workspace) { throw '임시 폴더가 이미 존재합니다.' }
    [void][IO.Directory]::CreateDirectory($Workspace)
    $copy = Join-Path $Workspace 'trial.zip'
    Copy-Item -LiteralPath $Zip -Destination $copy
    Assert-VelourZip $copy $Manifest
    $output = Join-Path $Workspace 'unpack'
    Expand-Archive -LiteralPath $copy -DestinationPath $output
    $base = Join-Path $output 'Velour_1.2.0_Windows'
    foreach ($part in @('Velour','panel')) {
        if ((Get-VelourState (Join-Path $base $part) $part $Manifest) -ne 'match') {
            throw "압축을 푼 파일이 원본과 다릅니다. $part"
        }
    }
    if ($Target -and (Test-VelourHasCp949 $Manifest) -and
        $Target.files.($Manifest.cp949.file) -ne $Manifest.files.($Manifest.cp949.file)) {
        $count = Convert-VelourNamesToCp949 (Join-Path $base $Manifest.cp949.file) $Manifest.cp949
        $part = $Manifest.cp949.file.Split('/')[0]
        if ($count -ne [int]$Manifest.cp949.strings -or
            (Get-VelourState (Join-Path $base $part) $part $Target) -ne 'match') {
            throw '한국어 이름 변환 결과가 예상과 다릅니다. 설치하지 않았습니다.'
        }
        Write-Host "효과 이름 $count 개를 한국어 Windows용(CP949)으로 바꾸고 SHA-256을 확인했습니다."
    }
    return $base
}

function Install-VelourFiles([string]$Source, [System.Collections.IDictionary]$Targets, $Manifest, [object[]]$Previous = @()) {
    # $Previous: 바꿔도 되는 알려진 이전 구성(예: UTF-8 이름 원본). 그 밖의 파일은 덮어쓰지 않는다.
    $staged = @{}
    $replaced = @{}
    $created = @()
    $movedOld = @()
    $done = $false
    foreach ($part in $Targets.Keys) {
        $destination = $Targets[$part]
        $state = Get-VelourState $destination $part $Manifest
        if ($state -eq 'conflict') {
            $known = @($Previous | Where-Object { $_ -and (Get-VelourState $destination $part $_) -eq 'match' })
            if (!$known.Count) { throw "기존 파일이 달라 덮어쓰지 않았습니다. $destination" }
            $replaced[$part] = $destination + '.old-' + [guid]::NewGuid().ToString('N')
        }
        if ($state -eq 'match') { continue }
        if ((Get-VelourState (Join-Path $Source $part) $part $Manifest) -ne 'match') {
            throw "설치할 파일이 다릅니다. $part"
        }
        $staged[$part] = $destination + '.stage-' + [guid]::NewGuid().ToString('N')
    }
    try {
        foreach ($part in $staged.Keys) {
            $stage = $staged[$part]
            [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($stage))
            Copy-Item -LiteralPath (Join-Path $Source $part) -Destination $stage -Recurse
            if ((Get-VelourState $stage $part $Manifest) -ne 'match') { throw '복사한 파일 검증 실패' }
        }
        foreach ($part in $Targets.Keys) {
            if (!$staged.ContainsKey($part)) { continue }
            if ($replaced.ContainsKey($part)) {
                [IO.Directory]::Move($Targets[$part],$replaced[$part])
                $movedOld += $part
            }
            [IO.Directory]::Move($staged[$part],$Targets[$part])
            $created += $part
        }
        foreach ($part in $Targets.Keys) {
            if ((Get-VelourState $Targets[$part] $part $Manifest) -ne 'match') { throw '최종 검증 실패' }
        }
        $done = $true
    } catch {
        foreach ($key in $created) {
            if ((Get-VelourState $Targets[$key] $key $Manifest) -eq 'match') {
                [IO.Directory]::Move($Targets[$key],$staged[$key])
            }
        }
        foreach ($key in $movedOld) {
            if (!(Test-Path -LiteralPath $Targets[$key])) { [IO.Directory]::Move($replaced[$key],$Targets[$key]) }
        }
        throw
    } finally {
        foreach ($name in $replaced.Keys) {
            $old = $replaced[$name]
            if ($done -and (Test-Path -LiteralPath $old)) { Remove-Item -LiteralPath $old -Recurse -Force }
            elseif (Test-Path -LiteralPath $old) { Write-Warning "이전 설치본을 복원하지 못해 보존했습니다. $old" }
        }
        foreach ($name in $staged.Keys) {
            $path = $staged[$name]
            if (Test-Path -LiteralPath $path) {
                if ((Get-VelourState $path $name $Manifest) -eq 'match') {
                    Remove-Item -LiteralPath $path -Recurse -Force
                } else { Write-Warning "불완전한 임시 복사본을 보존했습니다. $path" }
            }
        }
    }
}

function ConvertTo-VelourLiteral([string]$Text) {
    return "'" + $Text.Replace("'", "''") + "'"
}

function Get-VelourElevatedCommand([string]$Script, [string]$Zip, [string]$PremiereExe, [string]$Log, [string]$NameEncoding) {
    $call = '& ' + (ConvertTo-VelourLiteral $Script) + ' -Action Install -Zip ' + (ConvertTo-VelourLiteral $Zip)
    if ($PremiereExe) { $call += ' -PremiereExe ' + (ConvertTo-VelourLiteral $PremiereExe) }
    if ($NameEncoding) { $call += ' -NameEncoding ' + (ConvertTo-VelourLiteral $NameEncoding) }
    return 'Start-Transcript -LiteralPath ' + (ConvertTo-VelourLiteral $Log) + ' -Force | Out-Null; ' +
        'try { ' + $call + ' } catch { Write-Host (''오류: '' + $_.Exception.Message); exit 1 } ' +
        'finally { Stop-Transcript | Out-Null }'
}

function Get-VelourTranscriptBody([string[]]$Lines) {
    # 기록 머리글과 꼬리말은 Windows 언어에 따라 바뀌므로 별표 구분선 사이의 본문만 남긴다.
    $marks = @(for ($i = 0; $i -lt $Lines.Count; $i++) { if ($Lines[$i] -match '^\*{10,}$') { $i } })
    if ($marks.Count -lt 2) { return $Lines }
    $end = if ($marks.Count -ge 3) { $marks[2] - 1 } else { $Lines.Count - 1 }
    if ($end -le $marks[1]) { return @() }
    return $Lines[($marks[1] + 1)..$end]
}

function Invoke-VelourElevatedInstall([string]$Script, [string]$Zip, [string]$PremiereExe, [string]$NameEncoding) {
    # Windows 기본 실행 정책(Restricted)은 새 관리자 창에 적용되므로 이 한 프로세스에만 Bypass를 준다.
    # 그룹 정책으로 지정된 실행 정책은 이 옵션으로 바뀌지 않으며 영구 설정도 변경하지 않는다.
    $log = Join-Path ([IO.Path]::GetTempPath()) ('Velour-install-' + [guid]::NewGuid().ToString('N') + '.log')
    $command = Get-VelourElevatedCommand $Script $Zip $PremiereExe $log $NameEncoding
    $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($command))
    $shell = Join-Path $env:SystemRoot 'System32\WindowsPowerShell\v1.0\powershell.exe'
    try {
        try {
            $job = Start-Process -FilePath $shell -Verb RunAs -Wait -PassThru -WindowStyle Hidden `
                -ArgumentList "-NoProfile -ExecutionPolicy Bypass -EncodedCommand $encoded"
        } catch { throw 'VELOUR_UAC_CANCELLED  관리자 승인이 취소되어 아무것도 설치하지 않았습니다.' }
        if (Test-Path -LiteralPath $log) {
            Get-VelourTranscriptBody @(Get-Content -LiteralPath $log -Encoding UTF8) | Write-Host
        }
        if ($job.ExitCode -ne 0) { throw "VELOUR_INSTALL_FAILED  관리자 설치가 완료되지 않았습니다. 종료 코드 $($job.ExitCode)" }
        if (!(Test-Path -LiteralPath $log)) { throw 'VELOUR_INSTALL_FAILED  관리자 창의 실행 기록이 없습니다. 실행 정책이나 보안 프로그램을 확인하세요.' }
    } finally {
        if (Test-Path -LiteralPath $log) { Remove-Item -LiteralPath $log -Force }
    }
}

function Save-VelourTrial([string]$Zip, $Manifest) {
    $url = 'https://github.com/wonhp1/velour-windows/releases/download/v1.2.0/Velour-1.2.0-Windows-trial.zip'
    $dir = [IO.Path]::GetDirectoryName([IO.Path]::GetFullPath($Zip))
    Assert-VelourPath $dir
    [void][IO.Directory]::CreateDirectory($dir)
    $temp = Join-Path $dir ('download-' + [guid]::NewGuid().ToString('N') + '.zip')
    try {
        $ProgressPreference = 'SilentlyContinue'
        # 오래된 Windows 10의 PowerShell 5.1은 TLS 1.2를 기본으로 쓰지 않아 GitHub 다운로드가 실패할 수 있다.
        [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
        Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $temp -TimeoutSec 180 -ErrorAction Stop
        Assert-VelourZip $temp $Manifest
        [IO.File]::Move($temp,$Zip)
    } finally {
        if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Force }
    }
}
