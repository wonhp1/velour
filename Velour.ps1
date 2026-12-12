#requires -Version 5.1
[CmdletBinding()]
param(
    [ValidateSet('Detect','Check','Fetch','Inspect','Install','Verify')]
    [string]$Action = 'Check',
    [string]$Zip,
    [string]$PremiereExe,
    # Auto: 시스템 코드 페이지가 949(한국어)이면 효과 이름을 CP949로, 그 밖에는 원본 UTF-8로 설치한다.
    [ValidateSet('Auto','UTF8','CP949')]
    [string]$NameEncoding = 'Auto',
    [string]$Dmg
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
# PowerShell 7이 설치된 Mac에서도 같은 진입점을 지원한다.
if ($env:OS -ne 'Windows_NT') {
    if ([Environment]::OSVersion.Platform -eq 'Unix' -and (& uname -s) -eq 'Darwin') {
        if ($Zip -or $PremiereExe) { throw 'Mac에서는 Windows용 ZIP과 EXE를 사용할 수 없습니다.' }
        $macArgs = @($Action)
        if ($Dmg) { $macArgs += $Dmg }
        & /bin/zsh -f (Join-Path $PSScriptRoot 'macos/velour.zsh') @macArgs
        if ($LASTEXITCODE -ne 0) { throw 'Mac 환경 확인 또는 설치가 중단되었습니다.' }
        return
    }
    throw 'Linux와 WSL 대신 Premiere를 실행하는 로컬 컴퓨터에서 여세요.'
}
if ($Dmg) { throw 'Windows에서는 Mac용 DMG를 사용할 수 없습니다.' }
. (Join-Path $PSScriptRoot 'Velour.Core.ps1')
$native = (Get-ItemProperty -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Environment').PROCESSOR_ARCHITECTURE
if (!(Test-VelourX64 $native ([Environment]::Is64BitProcess))) {
    throw "이 시험판에는 Intel 또는 AMD x64 Windows와 64비트 PowerShell이 필요합니다. 감지한 CPU 환경은 $native 입니다."
}
Write-Host "OS=Windows CPU=$native"
if ($Action -eq 'Detect') { return }
$manifest = Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot 'checksums.json') -Encoding UTF8 | ConvertFrom-Json
$cache = Join-Path $PSScriptRoot 'input'
$asset = 'Velour-1.2.0-Windows-trial.zip'
if (!$Zip) { $Zip = Join-Path $cache $asset }
$os = Get-CimInstance Win32_OperatingSystem
if ([version]$os.Version -lt [version]'10.0' -or $os.ProductType -ne 1) {
    if ($Action -ne 'Check') { throw 'VELOUR_OS_UNSUPPORTED  배포본이 지정한 Windows 10 또는 11 PC에서 사용하세요.' }
    Write-Warning 'Windows 10 또는 11 PC에서만 설치 가능합니다. 여기서는 환경만 조회합니다.'
}
Write-Host "Windows $($os.Version) / $native / 메모리 $([math]::Round($os.TotalVisibleMemorySize/1MB,1)) GB"
Get-CimInstance Win32_VideoController | ForEach-Object { Write-Host "GPU $($_.Name) / 드라이버 $($_.DriverVersion)" }
$program = [Environment]::GetFolderPath('ProgramFiles')
$common = [Environment]::GetFolderPath('CommonProgramFilesX86')
$core = Join-Path $program 'Adobe\Common\Plug-ins\7.0\MediaCore'
$cep = Join-Path $common 'Adobe\CEP\extensions'
$targets = [ordered]@{Velour=(Join-Path $core 'Velour');panel=(Join-Path $cep 'kosh.velour')}
$localPanel = Join-Path $env:APPDATA 'Adobe\CEP\extensions\kosh.velour'
$hosts = @()
if ($PremiereExe) {
    $hosts = @(Get-Item -LiteralPath $PremiereExe)
} elseif (Test-Path -LiteralPath (Join-Path $program 'Adobe')) {
    $hosts = @(Get-ChildItem -LiteralPath (Join-Path $program 'Adobe') -Directory -Filter '*Premiere*' |
        ForEach-Object { Get-ChildItem -LiteralPath $_.FullName -File -Filter '*Premiere*.exe' })
}
$hosts = @($hosts | Where-Object { $_.Name -in @('Adobe Premiere Pro.exe','Adobe Premiere.exe') -and $_.VersionInfo.FileMajorPart -ge 22 })
foreach ($app in $hosts) { Write-Host "Premiere $($app.VersionInfo.FileVersion) / $($app.FullName)" }
if (!$hosts.Count) { Write-Warning 'Premiere 2022 이상을 찾지 못했습니다. 사용자 지정 위치라면 -PremiereExe로 실제 실행 파일을 지정하세요.' }
$running = @(Get-Process -Name 'Adobe Premiere Pro','Adobe Premiere','Adobe Media Encoder','AfterFX' -ErrorAction SilentlyContinue)
if ($running.Count) { Write-Warning 'Adobe 영상 앱이 열려 있습니다. 설치 전에 작업을 저장하고 직접 종료하세요.' }
$codePage = Get-VelourAnsiCodePage
$encoding = Resolve-VelourNameEncoding $NameEncoding $codePage
$target = Get-VelourTargetManifest $manifest $encoding
# 다른 이름 인코딩으로 설치된 같은 버전은 알려진 구성이므로 교체할 수 있다.
$alternates = @(@('UTF8','CP949') | Where-Object { $_ -ne $encoding } | ForEach-Object { Get-VelourTargetManifest $manifest $_ })
Write-Host "시스템 코드 페이지 $codePage / 효과 이름 $encoding"
if ($encoding -eq 'UTF8' -and $codePage -ne '65001') {
    Write-Warning '한국어가 아닌 Windows에서는 효과 이름의 한글이 깨져 보일 수 있습니다. 기능에는 영향이 없습니다.'
}
$conflict = (Test-Path -LiteralPath $localPanel) -or (Test-Path -LiteralPath (Join-Path $core 'Velour.aex'))
if ($conflict) { Write-Warning '사용자 패널 또는 별도 Velour 효과가 있어 중복 설치를 중단합니다.' }
$matched = 0
$outdated = 0
foreach ($part in $targets.Keys) {
    $state = Get-VelourState $targets[$part] $part $target
    if ($state -eq 'conflict' -and @($alternates | Where-Object { (Get-VelourState $targets[$part] $part $_) -eq 'match' }).Count) {
        $state = 'outdated'
    }
    Write-Host "$part = $state / $($targets[$part])"
    if ($state -eq 'match') { $matched++ }
    if ($state -eq 'outdated') { $outdated++ }
    if ($state -eq 'conflict') { $conflict = $true }
}
if ($outdated) { Write-Warning '이 PC에 맞지 않는 이름 인코딩의 Velour가 설치되어 있습니다. Install로 교체할 수 있습니다.' }
$dev = @(9..14 | Where-Object {
    $p = Get-ItemProperty -LiteralPath "HKCU:\Software\Adobe\CSXS.$_" -ErrorAction SilentlyContinue
    $p -and $p.PSObject.Properties['PlayerDebugMode'] -and $p.PlayerDebugMode -eq '1'
})
if ($dev.Count) { Write-Host "기존 패널 개발 설정이 켜진 CSXS 버전 $($dev -join ', ')" }
else { Write-Warning '서명 없는 패널이 안 보일 수 있습니다. Premiere의 창 > 효과에서 Velour를 검색할 수 있습니다.' }
Write-Host '이 도구는 레지스트리와 보안 설정을 변경하지 않습니다.'
if ($Action -eq 'Check') {
    if ($conflict -or !$hosts.Count -or $os.ProductType -ne 1 -or [version]$os.Version -lt [version]'10.0') { throw 'VELOUR_CHECK_BLOCKED  위 환경 확인 결과를 먼저 해결하세요.' }
    Write-Host '환경 조회 완료. Premiere 편집 화면, GPU 지원과 라이선스는 앱에서 별도로 확인하세요.'
    return
}
if ($Action -eq 'Verify') {
    if ($matched -ne 2 -or $conflict -or !$hosts.Count) { throw '설치 파일 또는 Premiere 상태를 확인하세요.' }
    Write-Host '효과 5개와 패널 6개의 파일 검증 통과. 실제 효과 적용과 내보내기는 별도입니다.'
    return
}
if ($Action -eq 'Fetch') {
    if (!(Test-Path -LiteralPath $Zip)) {
        if ($PSBoundParameters.ContainsKey('Zip')) { throw '직접 지정한 파일이 없습니다.' }
        Save-VelourTrial $Zip $manifest
    }
    Assert-VelourZip $Zip $manifest
    Write-Host 'ZIP SHA-256 일치. 설치는 아직 실행하지 않았습니다.'
    return
}
if ($Action -eq 'Install') {
    if (!$hosts.Count -or $conflict) { throw 'Premiere 미확인 또는 기존 설치와 충돌합니다. 덮어쓰지 않습니다.' }
    if ($matched -eq 2) { Write-Host '같은 버전이 이미 있습니다. 다시 설치하지 않습니다.'; return }
    if ($running.Count) { throw '열려 있는 Adobe 영상 앱을 종료한 뒤 다시 시도하세요.' }
    $user = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
    if (!$user.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        # 승인 창을 띄우기 전에 원본을 받아 검증하고, 관리자 창의 출력은 로그로 받아 이 창에 보여 준다.
        if (!(Test-Path -LiteralPath $Zip)) {
            if ($PSBoundParameters.ContainsKey('Zip')) { throw '직접 지정한 파일이 없습니다.' }
            Write-Host '공개 릴리스에서 원본 ZIP을 받습니다.'
            Save-VelourTrial $Zip $manifest
        }
        Assert-VelourZip $Zip $manifest
        $installArgs = @{ Script = $PSCommandPath; Zip = (Resolve-Path -LiteralPath $Zip).Path; NameEncoding = $encoding }
        if ($PremiereExe) { $installArgs.PremiereExe = (Resolve-Path -LiteralPath $PremiereExe).Path }
        Write-Host '관리자 승인 창(UAC)이 열립니다. 직접 [예]를 눌러 주세요.'
        Invoke-VelourElevatedInstall @installArgs
        Write-Host '설치를 마쳤습니다. 일반 권한에서 -Action Verify로 확인하세요.'
        return
    }
}
Assert-VelourZip $Zip $manifest
$tempDir = Join-Path ([IO.Path]::GetTempPath()) ('Velour-' + [guid]::NewGuid().ToString('N'))
try {
    $source = Expand-VelourPackage $Zip $tempDir $manifest $target
    Write-Host 'ZIP과 내부 파일 11개의 SHA-256 일치. 원본 배치 파일은 실행하지 않습니다.'
    if ($Action -eq 'Install') {
        Install-VelourFiles $source $targets $target $alternates
        Write-Host '파일 복사와 검증을 마쳤습니다. Premiere에서 효과와 패널을 각각 시험하세요.'
    }
} finally {
    if (Test-Path -LiteralPath $tempDir) { Remove-Item -LiteralPath $tempDir -Recurse -Force }
}
