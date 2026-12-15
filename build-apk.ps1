$ErrorActionPreference='Stop'
Set-Location $PSScriptRoot
$file=Join-Path $PSScriptRoot 'android/gradle/wrapper/gradle-wrapper.properties'
$original=[IO.File]::ReadAllBytes($file)
$zip=Join-Path $env:USERPROFILE 'Downloads/gradle-9.3.1-bin.zip'
try {
 if(Test-Path -LiteralPath $zip){
  if((Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash -ne 'b266d5ff6b90eada6dc3b20cb090e3731302e553a27c5d3e4df1f0d76beaff06'){throw 'Gradle ZIP checksum mismatch. Replace or move that file.'}
  $url=([uri]$zip).AbsoluteUri
  $text=[IO.File]::ReadAllText($file) -replace '(?m)^distributionUrl=.*', "distributionUrl=$url"
  [IO.File]::WriteAllText($file,$text,[Text.Encoding]::ASCII)
 }
 flutter pub get
 if($LASTEXITCODE -ne 0){throw 'Package resolution failed'}
 flutter build apk --release
 if($LASTEXITCODE -ne 0){throw 'Build failed'}
 explorer.exe .\build\app\outputs\flutter-apk
} finally {
 [IO.File]::WriteAllBytes($file,$original)
}
