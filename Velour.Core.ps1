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

function Assert-VelourPath([string]$Path) {
    # 접합점이나 심볼릭 링크를 통해 다른 폴더에 기록하지 않는다.
    $cursor = [IO.Path]::GetFullPath($Path)
    while ($cursor) {
        if (Test-Path -LiteralPath $cursor) {
            $entry = Get-Item -LiteralPath $cursor -Force
            if ($entry.Attributes -band [IO.FileAttributes]::ReparsePoint) {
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
            if ($entry.Attributes -band [IO.FileAttributes]::ReparsePoint) { return 'conflict' }
            if ($entry.PSIsContainer) { $pending.Push($entry.FullName) } else { $count++ }
        }
    }
    if ($count -ne $list.Count) { return 'conflict' }
    return 'match'
}

function Expand-VelourPackage([string]$Zip, [string]$Workspace, $Manifest) {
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
    return $base
}

function Install-VelourFiles([string]$Source, [System.Collections.IDictionary]$Targets, $Manifest) {
    $staged = @{}
    $created = @()
    foreach ($part in $Targets.Keys) {
        $destination = $Targets[$part]
        $state = Get-VelourState $destination $part $Manifest
        if ($state -eq 'conflict') { throw "기존 파일이 달라 덮어쓰지 않았습니다. $destination" }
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
            [IO.Directory]::Move($staged[$part],$Targets[$part])
            $created += $part
        }
        foreach ($part in $Targets.Keys) {
            if ((Get-VelourState $Targets[$part] $part $Manifest) -ne 'match') { throw '최종 검증 실패' }
        }
    } catch {
        foreach ($key in $created) {
            if ((Get-VelourState $Targets[$key] $key $Manifest) -eq 'match') {
                [IO.Directory]::Move($Targets[$key],$staged[$key])
            }
        }
        throw
    } finally {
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

function Save-VelourTrial([string]$Zip, $Manifest) {
    $url = 'https://github.com/wonhp1/velour-windows/releases/download/v1.2.0/Velour-1.2.0-Windows-trial.zip'
    $dir = [IO.Path]::GetDirectoryName([IO.Path]::GetFullPath($Zip))
    Assert-VelourPath $dir
    [void][IO.Directory]::CreateDirectory($dir)
    $temp = Join-Path $dir ('download-' + [guid]::NewGuid().ToString('N') + '.zip')
    try {
        $ProgressPreference = 'SilentlyContinue'
        Invoke-WebRequest -UseBasicParsing -Uri $url -OutFile $temp -TimeoutSec 180 -ErrorAction Stop
        Assert-VelourZip $temp $Manifest
        [IO.File]::Move($temp,$Zip)
    } finally {
        if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Force }
    }
}
