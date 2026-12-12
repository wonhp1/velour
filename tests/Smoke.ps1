$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
$repo = Split-Path -Parent $PSScriptRoot
. (Join-Path $repo 'Velour.Core.ps1')
function Assert-True([bool]$Condition, [string]$Text) { if (!$Condition) { throw $Text }; Write-Host "PASS $Text" }
function Assert-Rejected([scriptblock]$Code, [string]$Text, [string]$Pattern) {
    try { & $Code } catch {
        if ($_.Exception.Message -notmatch $Pattern) { throw }
        Write-Host "PASS $Text"
        return
    }
    throw $Text
}
foreach ($file in Get-ChildItem -LiteralPath $repo -Filter '*.ps1') {
    $issues=$null
    $null=[Management.Automation.Language.Parser]::ParseFile($file.FullName,[ref]$null,[ref]$issues)
    Assert-True ($issues.Count -eq 0) "parse $($file.Name)"
}
Assert-True (Test-VelourX64 AMD64 $true) 'Intel/AMD x64'
Assert-True (!(Test-VelourX64 ARM64 $true)) 'ARM64 blocked'
Assert-True (!(Test-VelourX64 AMD64 $false)) '32-bit shell blocked'
$odd="C:\Users\o'neil\바탕 화면\Velour (1)\Velour.ps1"
$elevated=Get-VelourElevatedCommand $odd 'D:\다운로드\trial.zip' '' 'C:\Temp\v.log'
$tokens=$null; $issues=$null
$ast=[Management.Automation.Language.Parser]::ParseInput($elevated,[ref]$tokens,[ref]$issues)
Assert-True ($issues.Count -eq 0) 'elevated command parses'
$scriptArg=$ast.FindAll({ param($n) $n -is [Management.Automation.Language.StringConstantExpressionAst] -and $n.Value -eq $odd }, $true)
Assert-True (@($scriptArg).Count -eq 1) 'elevated command keeps quoted Korean path'
Assert-True ($elevated -notmatch 'PremiereExe') 'no empty PremiereExe argument'
$stars='**********************'
$body=@(Get-VelourTranscriptBody @($stars,'시작 시간: 1','사용자 이름: x',$stars,'OS=Windows','설치 완료',$stars,'종료 시간: 2',$stars))
Assert-True ($body.Count -eq 2 -and $body[0] -eq 'OS=Windows' -and $body[1] -eq '설치 완료') 'transcript header removed'
Assert-True (@(Get-VelourTranscriptBody @('그대로')).Count -eq 1) 'plain log kept'
$manifest=Get-Content (Join-Path $repo 'checksums.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$root=Join-Path ([IO.Path]::GetTempPath()) ('Velour-test-' + [guid]::NewGuid().ToString('N'))
try {
    $src=Join-Path $root 'Velour_1.2.0_Windows'
    $files=@($manifest.files.PSObject.Properties)
    Assert-True ($files.Count -eq 11) '11 expected files'
    foreach ($entry in $files) {
        $file=Join-Path $src $entry.Name
        [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName($file))
        [IO.File]::WriteAllText($file,'fixture ' + $entry.Name)
        $entry.Value=(Get-FileHash -LiteralPath $file -Algorithm SHA256).Hash
    }
    $zip=Join-Path $root '설치 시험판.zip'
    Compress-Archive -LiteralPath $src -DestinationPath $zip
    Assert-Rejected { Assert-VelourZip $zip $manifest } 'reject foreign ZIP' 'SHA-256'
    $manifest.zip=(Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash
    $base=Expand-VelourPackage $zip (Join-Path $root '한글 경로') $manifest
    $dest=[ordered]@{Velour=(Join-Path $root 'MediaCore/Velour');panel=(Join-Path $root 'Common Files/kosh.velour')}
    Install-VelourFiles $base $dest $manifest
    foreach ($key in $dest.Keys) {
        Assert-True ((Get-VelourState $dest[$key] $key $manifest) -eq 'match') "installed $key"
    }
    $file=Join-Path $dest.Velour 'Velour.aex'
    [IO.File]::SetLastWriteTimeUtc($file,[datetime]'2020-01-01')
    Install-VelourFiles $base $dest $manifest
    Assert-True ((Get-Item -LiteralPath $file).LastWriteTimeUtc.Year -eq 2020) 'repeat install did not write'
    $custom=Join-Path $dest.panel 'index.html'
    [IO.File]::WriteAllText($custom,'keep')
    Assert-Rejected { Install-VelourFiles $base $dest $manifest } 'changed panel preserved' '기존 파일'
    Assert-True ([IO.File]::ReadAllText($custom) -eq 'keep') 'custom file intact'
    $dest.Velour=Join-Path $root 'new/Velour'
    Assert-Rejected { Install-VelourFiles $base $dest $manifest } 'reject before partial install' '기존 파일'
    Assert-True (!(Test-Path -LiteralPath $dest.Velour)) 'no partial copy'
    if ($env:OS -eq 'Windows_NT') {
        $junction=Join-Path $root 'redirect'
        New-Item -ItemType Junction -Path $junction -Target $dest.panel | Out-Null
        try { Assert-Rejected { Assert-VelourPath $junction } 'block junction' '연결된 경로' }
        finally { [IO.Directory]::Delete($junction) }
    }
} finally {
    if (Test-Path -LiteralPath $root) { Remove-Item -LiteralPath $root -Recurse -Force }
}
