#requires -Version 5.1
[CmdletBinding()]
param(
    [ValidateSet('Check','Fetch','Inspect','Install','Verify')]
    [string]$Action = 'Check',
    [string]$Zip,
    [string]$PremiereExe
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
. (Join-Path $PSScriptRoot 'Velour.Core.ps1')
$manifest = Get-Content -Raw -LiteralPath (Join-Path $PSScriptRoot 'checksums.json') -Encoding UTF8 | ConvertFrom-Json
$cache = Join-Path $PSScriptRoot 'input'
$asset = 'Velour-1.2.0-Windows-trial.zip'
if (!$Zip) { $Zip = Join-Path $cache $asset }
if ($env:OS -ne 'Windows_NT') { throw 'Windows에서 실행하세요. WSL에서는 Windows PowerShell을 여세요.' }
$native = (Get-ItemProperty -LiteralPath 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Environment').PROCESSOR_ARCHITECTURE
if (!(Test-VelourX64 $native ([Environment]::Is64BitProcess))) {
    throw "이 시험판에는 Intel 또는 AMD x64 Windows와 64비트 PowerShell이 필요합니다. 감지한 CPU 환경은 $native 입니다."
}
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
$conflict = (Test-Path -LiteralPath $localPanel) -or (Test-Path -LiteralPath (Join-Path $core 'Velour.aex'))
if ($conflict) { Write-Warning '사용자 패널 또는 별도 Velour 효과가 있어 중복 설치를 중단합니다.' }
$matched = 0
foreach ($part in $targets.Keys) {
    $state = Get-VelourState $targets[$part] $part $manifest
    Write-Host "$part = $state / $($targets[$part])"
    if ($state -eq 'match') { $matched++ }
    if ($state -eq 'conflict') { $conflict = $true }
}
$dev = @(9..14 | Where-Object {
    (Get-ItemPropertyValue -LiteralPath "HKCU:\Software\Adobe\CSXS.$_" -Name PlayerDebugMode -ErrorAction SilentlyContinue) -eq '1'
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
        Assert-VelourPath $cache
        [void][IO.Directory]::CreateDirectory($cache)
        $temp = Join-Path $cache ("download-" + [guid]::NewGuid().ToString('N') + '.zip')
        try {
            if (!(Get-Command gh.exe -ErrorAction SilentlyContinue)) { throw 'GitHub CLI가 없습니다. 안내서의 브라우저 다운로드를 사용하세요.' }
            & gh.exe release download 'v1.2.0' --repo 'wonhp1/velour-windows-assets' --pattern $asset --output $temp
            if ($LASTEXITCODE -ne 0) { throw 'GitHub 계정의 원본 접근 권한을 확인하세요. 토큰을 대화창에 보내지 마세요.' }
            Assert-VelourZip $temp $manifest
            [IO.File]::Move($temp,$Zip)
        } finally {
            if (Test-Path -LiteralPath $temp) { Remove-Item -LiteralPath $temp -Force }
        }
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
    if (!$user.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { throw 'Install 단계에서만 관리자 승인이 필요합니다.' }
}
Assert-VelourZip $Zip $manifest
$tempDir = Join-Path ([IO.Path]::GetTempPath()) ('Velour-' + [guid]::NewGuid().ToString('N'))
try {
    $source = Expand-VelourPackage $Zip $tempDir $manifest
    Write-Host 'ZIP과 내부 파일 11개의 SHA-256 일치. 원본 배치 파일은 실행하지 않습니다.'
    if ($Action -eq 'Install') {
        Install-VelourFiles $source $targets $manifest
        Write-Host '파일 복사와 검증을 마쳤습니다. Premiere에서 효과와 패널을 각각 시험하세요.'
    }
} finally {
    if (Test-Path -LiteralPath $tempDir) { Remove-Item -LiteralPath $tempDir -Recurse -Force }
}
