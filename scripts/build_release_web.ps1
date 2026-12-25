param(
    [ValidateSet('all', 'admin', 'staff', 'customer')]
    [string]$Target = 'all',
    [string]$StaffBaseHref = '/woodcraft/staff/',
    [string]$CustomerBaseHref = '/woodcraft/customer/'
)

$ErrorActionPreference = 'Stop'

$RepoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$FlutterCmd = if (Test-Path 'E:\flutter\flutter_sdk\bin\flutter.bat') {
    'E:\flutter\flutter_sdk\bin\flutter.bat'
} else {
    'flutter'
}

function Normalize-BaseHref {
    param([string]$Href)
    $clean = $Href.Trim()
    if (-not $clean.StartsWith('/')) { $clean = '/' + $clean }
    if (-not $clean.EndsWith('/')) { $clean = $clean + '/' }
    return $clean
}

function Write-SpaHtaccess {
    param(
        [string]$WebDir,
        [string]$BaseHref
    )

    $htaccessContent = @"
<IfModule mod_rewrite.c>
  RewriteEngine On
  RewriteBase $BaseHref
  RewriteRule ^index\.html$ - [L]
  RewriteCond %{REQUEST_FILENAME} !-f
  RewriteCond %{REQUEST_FILENAME} !-d
  RewriteRule . ${BaseHref}index.html [L]
</IfModule>

<IfModule mod_headers.c>
  <FilesMatch "^(index\.html|flutter_bootstrap\.js|flutter_service_worker\.js|version\.json)$">
    Header set Cache-Control "no-cache, no-store, must-revalidate"
  </FilesMatch>
</IfModule>
"@
    $htaccessPath = Join-Path $WebDir '.htaccess'
    [System.IO.File]::WriteAllText($htaccessPath, $htaccessContent, (New-Object System.Text.UTF8Encoding($false)))
}

function Test-FlutterWebOutput {
    param([string]$WebDir)

    $requiredFiles = @('index.html', 'flutter_bootstrap.js', 'main.dart.js', '.htaccess')
    foreach ($f in $requiredFiles) {
        $p = Join-Path $WebDir $f
        if (-not (Test-Path $p)) {
            throw "Web build verification failed ($WebDir): missing $f"
        }
    }
}

function Build-FlutterWebApp {
    param(
        [string]$AppDirName,
        [string]$BaseHref
    )

    $normHref = Normalize-BaseHref -Href $BaseHref
    $appDir = Join-Path $RepoRoot $AppDirName
    $webDir = Join-Path $appDir 'build\web'

    Write-Host "=== Building Flutter Web release for $AppDirName (base-href: $normHref) ==="
    Push-Location $appDir
    try {
        & $FlutterCmd build web --release --base-href="$normHref"
        if ($LASTEXITCODE -ne 0) {
            throw "flutter build web --release failed for $AppDirName (exit $LASTEXITCODE)"
        }

        Write-SpaHtaccess -WebDir $webDir -BaseHref $normHref
        Test-FlutterWebOutput -WebDir $webDir

        $mainJs = Get-Item (Join-Path $webDir 'main.dart.js')
        Write-Host "Verified web build: $webDir (main.dart.js: $([Math]::Round($mainJs.Length / 1MB, 2)) MB, base-href: $normHref)"
    } finally {
        Pop-Location
    }
}

function Build-AdminPanelWeb {
    $adminDir = Join-Path $RepoRoot 'adminpanel'
    $distDir = Join-Path $adminDir 'dist'

    Write-Host "=== Building React Admin Panel web release ==="
    Push-Location $adminDir
    try {
        npm run build
        if ($LASTEXITCODE -ne 0) {
            throw "npm run build failed for adminpanel (exit $LASTEXITCODE)"
        }

        foreach ($f in @('index.html', '.htaccess')) {
            if (-not (Test-Path (Join-Path $distDir $f))) {
                throw "Admin Panel build verification failed ($distDir): missing $f"
            }
        }
        Write-Host "Verified Admin Panel web build: $distDir (base: /woodcraft/adminportal/)"
    } finally {
        Pop-Location
    }
}

if ($Target -eq 'all' -or $Target -eq 'admin') {
    Build-AdminPanelWeb
}
if ($Target -eq 'all' -or $Target -eq 'staff') {
    Build-FlutterWebApp -AppDirName 'staff_app' -BaseHref $StaffBaseHref
}
if ($Target -eq 'all' -or $Target -eq 'customer') {
    Build-FlutterWebApp -AppDirName 'customer_app' -BaseHref $CustomerBaseHref
}

Write-Host ""
Write-Host "All requested web builds completed and verified!"
