param(
    [string]$PluginPath = 'C:\ProgramData\aviutl2\Plugin\SYNC_MentalFX\SYNC_MentalFX.auf2',
    [string]$ImageDirectory,
    [switch]$Benchmark
)

# インストール済みの本番AUF2の描画結果を、AviUtl2を起動せずに確認する。
$ErrorActionPreference = 'Stop'
$projectDirectory = Split-Path -Parent $PSScriptRoot
$outputDirectory = Join-Path $projectDirectory 'Win64\Verification'
$dcuDirectory = Join-Path $outputDirectory 'DCU'
$delphi = 'C:\Program Files (x86)\Embarcadero\Studio\37.0'
$compiler = Join-Path $delphi 'bin\dcc64.exe'
$libraryDirectory = Join-Path $delphi 'lib\Win64\release'
$PluginPath = [IO.Path]::GetFullPath($PluginPath)
if (-not $ImageDirectory) { $ImageDirectory = Join-Path $outputDirectory 'Images' }
$ImageDirectory = [IO.Path]::GetFullPath($ImageDirectory)
New-Item -ItemType Directory -Path $dcuDirectory -Force | Out-Null
Push-Location $PSScriptRoot
try {
    $compilerArguments = @('--no-config', '-B', '-Q', '-TX.exe', '-$R+', '-$Q+',
        '-NSSystem;Winapi;Vcl', "-U$libraryDirectory;$libraryDirectory\JA",
        "-E$outputDirectory", "-NU$dcuDirectory", 'MentalFX_RenderTests.dpr')
    & $compiler @compilerArguments
    if ($LASTEXITCODE -ne 0) { throw 'MentalFX verification build failed.' }
    $testArguments = @($PluginPath, $ImageDirectory)
    if ($Benchmark) { $testArguments += '--benchmark' }
    & (Join-Path $outputDirectory 'MentalFX_RenderTests.exe') @testArguments
    if ($LASTEXITCODE -ne 0) { throw 'Production AUF2 verification failed.' }
}
finally { Pop-Location }
