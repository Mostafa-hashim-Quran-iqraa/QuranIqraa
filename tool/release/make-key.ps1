# Makes the upload key of Google Play once, then builds the signed bundle into
# release\google-play. Run it again for each new version: the key is kept.
# Raise both parts of the version in pubspec.yaml first (1.3.0+6 to 1.3.1+7):
# Google Play shows the name, and needs a higher number.
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path "$PSScriptRoot\..\..").Path
$store = "$root\android\upload-keystore.jks"
$properties = "$root\android\key.properties"
$jbr = "$env:ProgramFiles\Android\Android Studio\jbr"
$keytool = "$jbr\bin\keytool.exe"
if (-not (Test-Path $keytool)) { throw "keytool was not found in $jbr" }

# Every version built so far. The same one may be built again.
$history = "$root\store\versions.txt"
$version = (Select-String -Path "$root\pubspec.yaml" -Pattern '^version:\s*(\S+)').Matches[0].Groups[1].Value
$name, $number = $version -split '\+'
$built = @(Get-Content $history | Where-Object { $_ })
foreach ($old in $built) {
    $oldName, $oldNumber = $old -split '\+'
    if ($old -ne $version -and ($oldName -eq $name -or [int]$oldNumber -ge [int]$number)) {
        throw "Version $version comes after $old. Raise the name and the number in pubspec.yaml."
    }
}

function Read-Password($prompt) {
    $secret = Read-Host $prompt -AsSecureString
    (New-Object System.Net.NetworkCredential('', $secret)).Password
}

if ((Test-Path $store) -and -not (Test-Path $properties)) {
    throw "upload-keystore.jks is there without key.properties. Restore key.properties from your backup."
}
if ((Test-Path $properties) -and -not (Test-Path $store)) {
    throw "key.properties is there without upload-keystore.jks. Restore the key from your backup."
}
if (-not (Test-Path $store)) {
    # Asked for, unless IQRAA_KEY_PASSWORD already holds it.
    $given = $env:IQRAA_KEY_PASSWORD
    if ($given) { $password = $given } else {
        Write-Host 'Choose a password for the upload key. Nothing shows while you type.'
        $password = Read-Password 'Password (8 or more English letters, digits or signs)'
    }
    if ($password -cnotmatch '^[!-~]{8,}$') {
        throw 'Use 8 or more English letters, digits or signs, without spaces.'
    }
    if (-not $given -and $password -cne (Read-Password 'The same password again')) {
        throw 'The two passwords are not the same. Nothing was made.'
    }
    $env:IQRAA_KEY_PASSWORD = $password
    try {
        & $keytool -genkeypair -keystore $store -storetype PKCS12 -alias upload `
            -keyalg RSA -keysize 4096 -validity 10000 `
            -dname 'CN=Mushaf Iqraa, O=Iqraa, L=Riyadh, C=SA' `
            '-storepass:env' IQRAA_KEY_PASSWORD
        if ($LASTEXITCODE -ne 0) { throw 'keytool could not make the key.' }
    } finally {
        Remove-Item Env:\IQRAA_KEY_PASSWORD
    }
    $escaped = $password.Replace('\', '\\')
    $lines = 'storeFile=upload-keystore.jks', "storePassword=$escaped",
        'keyAlias=upload', "keyPassword=$escaped"
    # Without a byte order mark, which Gradle would read as part of a name.
    [IO.File]::WriteAllLines($properties, [string[]]$lines)
}

$flutter = "$env:USERPROFILE\fvm\versions\3.50.0\bin\flutter.bat"
if (-not (Test-Path $flutter)) { $flutter = 'flutter' }
$env:JAVA_HOME = $jbr
Push-Location $root
try {
    & $flutter build appbundle --release --target-platform 'android-arm,android-arm64'
    if ($LASTEXITCODE -ne 0) { throw 'The build failed.' }
} finally {
    Pop-Location
}

$aab = "$root\build\app\outputs\bundle\release\app-release.aab"
$owner = & $keytool -printcert -jarfile $aab | Out-String
if ($owner -notmatch 'CN=Mushaf Iqraa') { throw 'The bundle is not signed with the upload key.' }
$out = "$root\release\google-play"
New-Item -ItemType Directory -Force $out | Out-Null
$bundle = "$out\mushaf-iqraa-$version.aab"
Copy-Item $aab $bundle -Force
if ($built -notcontains $version) {
    [IO.File]::AppendAllText($history, "$version`n")
}
Write-Host ''
Write-Host "Ready for Google Play: $bundle"
Write-Host 'Keep a copy of these two files, and the password, in a safe place off this computer:'
Write-Host "  $store"
Write-Host "  $properties"
