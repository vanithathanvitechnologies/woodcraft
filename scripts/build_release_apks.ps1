param(
    [ValidateSet('all', 'staff', 'customer')]
    [string]$Target = 'all'
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$FlutterCmd = if (Test-Path 'E:\flutter\flutter_sdk\bin\flutter.bat') {
    'E:\flutter\flutter_sdk\bin\flutter.bat'
} else {
    'flutter'
}

function Test-ReleaseApk {
    param(
        [string]$ApkPath
    )

    if (-not (Test-Path $ApkPath)) {
        throw "Release APK not found: $ApkPath"
    }

    $zip = [System.IO.Compression.ZipFile]::OpenRead($ApkPath)
    try {
        $names = @($zip.Entries | ForEach-Object { $_.FullName })
        $requiredLibs = @(
            'lib/arm64-v8a/libflutter.so',
            'lib/arm64-v8a/libapp.so',
            'lib/armeabi-v7a/libflutter.so',
            'lib/armeabi-v7a/libapp.so',
            'lib/x86_64/libflutter.so',
            'lib/x86_64/libapp.so'
        )
        foreach ($lib in $requiredLibs) {
            if ($names -notcontains $lib) {
                throw "APK verification failed ($ApkPath): missing $lib"
            }
        }
        if ($names -contains 'assets/flutter_assets/kernel_blob.bin') {
            throw "APK verification failed ($ApkPath): contains debug kernel_blob.bin (not a release build)"
        }
    } finally {
        $zip.Dispose()
    }
}

function Build-AppReleaseApk {
    param(
        [string]$AppDirName,
        [string]$FriendlyApkName
    )

    $appDir = Join-Path $RepoRoot $AppDirName
    Write-Host "=== Building release APK for $AppDirName ==="
    Push-Location $appDir
    try {
        $flutterApkDir = Join-Path $appDir 'build\app\outputs\flutter-apk'
        if (Test-Path $flutterApkDir) {
            Get-ChildItem $flutterApkDir -Filter 'app-debug.apk*' -ErrorAction SilentlyContinue | Remove-Item -Force
        }

        & $FlutterCmd build apk --release
        if ($LASTEXITCODE -ne 0) {
            throw "flutter build apk --release failed for $AppDirName (exit $LASTEXITCODE)"
        }

        $releaseApk = Join-Path $flutterApkDir 'app-release.apk'
        Test-ReleaseApk -ApkPath $releaseApk

        $friendlyPath = Join-Path $flutterApkDir $FriendlyApkName
        Copy-Item -Path $releaseApk -Destination $friendlyPath -Force
        Test-ReleaseApk -ApkPath $friendlyPath

        $info = Get-Item $friendlyPath
        $sha1 = (Get-FileHash $friendlyPath -Algorithm SHA1).Hash.ToLower()
        Write-Host "Verified release APK: $($info.FullName) ($([Math]::Round($info.Length / 1MB, 2)) MB, SHA1: $sha1)"
    } finally {
        Pop-Location
    }
}

if ($Target -eq 'all' -or $Target -eq 'staff') {
    Build-AppReleaseApk -AppDirName 'staff_app' -FriendlyApkName 'staff_app.apk'
}
if ($Target -eq 'all' -or $Target -eq 'customer') {
    Build-AppReleaseApk -AppDirName 'customer_app' -FriendlyApkName 'customer_app.apk'
}
