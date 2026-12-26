param(
    [Parameter(Mandatory=$true)]
    [string]$AirSdkPath,
    [switch]$PackageDesktop
)

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
$BuildDir = Join-Path $Root "build"
$DistDir = Join-Path $Root "dist"

New-Item -ItemType Directory -Force -Path $BuildDir, $DistDir | Out-Null

# Ensure icons exist
if (-not (Test-Path (Join-Path $Root "assets\icons\icon-1024.png"))) {
    node (Join-Path $Root "scripts\generate-icons.mjs") (Join-Path $Root "assets\icons")
}

$IconsDest = Join-Path $BuildDir "icons"
if (Test-Path $IconsDest) { Remove-Item -Recurse -Force $IconsDest }
Copy-Item -Recurse (Join-Path $Root "assets\icons") $IconsDest

$Mxmlc = Join-Path $AirSdkPath "lib\mxmlc-cli.jar"
$Adt = Join-Path $AirSdkPath "lib\adt.jar"
if (-not (Test-Path $Mxmlc)) {
    throw "AIR SDK not found at $AirSdkPath (missing lib\mxmlc-cli.jar)"
}

Write-Host "Compiling ArtixLauncher.swf..."
& java "-Dflexlib=$AirSdkPath\frameworks" -jar $Mxmlc "+configname=air" "-source-path=$Root\src" "-debug=false" "-optimize=true" "-output=$BuildDir\ArtixLauncher.swf" "$Root\src\ArtixLauncher.as"
if ($LASTEXITCODE -ne 0) { throw "mxmlc compilation failed." }

Copy-Item (Join-Path $Root "ArtixLauncher-app.xml") (Join-Path $BuildDir "ArtixLauncher-app.xml") -Force

Write-Host "Validating AIR descriptor..."
& java -jar $Adt -cfg (Join-Path $Root "adt.cfg") -prepare "$BuildDir\ArtixLauncher.airi" "$BuildDir\ArtixLauncher-app.xml" -C $BuildDir ArtixLauncher.swf icons
if ($LASTEXITCODE -ne 0) { throw "adt validation failed." }

Write-Host "Build succeeded: $BuildDir\ArtixLauncher.swf"

if ($PackageDesktop) {
    $Cert = Join-Path $BuildDir "dev-desktop.p12"
    if (-not (Test-Path $Cert)) {
        & java -jar $Adt -certificate -cn ArtixMobileLauncher 2048-RSA $Cert artixdev
    }
    $OutBundle = Join-Path $DistDir "ArtixMobileLauncher-Windows"
    if (Test-Path $OutBundle) { Remove-Item -Recurse -Force $OutBundle }
    & java -jar $Adt -package -storetype pkcs12 -keystore $Cert -storepass artixdev -target bundle -arch x64 $OutBundle "$BuildDir\ArtixLauncher-app.xml" -C $BuildDir ArtixLauncher.swf icons
    if ($LASTEXITCODE -ne 0) { throw "Desktop packaging failed." }
    Write-Host "Desktop bundle ready at: $OutBundle"
}
