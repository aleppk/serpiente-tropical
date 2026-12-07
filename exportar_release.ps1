# Exporta Serpiente Tropical firmada con la clave de publicacion (AAB para Google Play + APK de prueba).
# Lee la contrasena de ..\Serpiente_CLAVE_PUBLICACION\LEEME_CLAVE.txt y la pasa a Godot solo en este proceso.
# Godot (godot_console) puede quedarse colgado al terminar porque el demonio de Gradle mantiene abierta la consola:
# por eso se lanza con Start-Process, se espera a que aparezca el archivo y se cierran los procesos al final.
$ErrorActionPreference = 'Stop'
$proy  = $PSScriptRoot
$clave = Join-Path (Split-Path $proy -Parent) 'Serpiente_CLAVE_PUBLICACION'
$godot = 'C:\workspace\godot-portable\godot_console.exe'
$lin = Get-Content (Join-Path $clave 'LEEME_CLAVE.txt') | Where-Object { $_ -like 'Contrasena*' } | Select-Object -First 1
$env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH     = Join-Path $clave 'serpiente-release.keystore'
$env:GODOT_ANDROID_KEYSTORE_RELEASE_USER     = 'serpiente'
$env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = ($lin -split ':\s*',2)[1].Trim()
$env:JAVA_HOME = 'C:\Program Files\Microsoft\jdk-17.0.21.21-hotspot'
foreach ($par in @(@('Android','build/Serpiente_1.0.aab'), @('Android APK','build/Serpiente_1.0.apk'))) {
    $destino = Join-Path $proy $par[1]
    if (Test-Path $destino) { Remove-Item $destino -Force }
    $p = Start-Process $godot -PassThru -WindowStyle Hidden -ArgumentList '--headless','--path',"`"$proy`"",'--export-release',"`"$($par[0])`"",$par[1]
    $t = 0
    while (-not (Test-Path $destino) -and -not $p.HasExited -and $t -lt 120) { Start-Sleep 10; $t++ }   # hasta 20 min
    Start-Sleep 5
    Get-Process godot_console, java -ErrorAction SilentlyContinue | Stop-Process -Force
    if (-not (Test-Path $destino)) { Write-Error "Fallo la exportacion de $($par[0])" }
}
Remove-Item Env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD
Get-ChildItem (Join-Path $proy 'build') -Filter 'Serpiente_1.0.*' | Select-Object Name, Length