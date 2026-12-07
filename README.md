# Serpiente Tropical

El clásico juego de la serpiente para Android, en una isla tropical, hecho con **Godot 4.7.2** y GDScript: desliza el dedo para girar, come frutas (+10) y estrellas doradas (+50), y bate tu récord en tres modos (Clásico, Sin paredes y Contrarreloj de 60 s).

- Sin anuncios, sin compras dentro de la app, sin cuentas, sin analítica y **sin permiso de Internet**. Los récords y ajustes se guardan solo en el móvil.
- Único permiso: vibración (se puede desactivar en los ajustes del juego).
- Todo se genera por código (fondo, serpiente, frutas, iconos y sonidos). La única pieza externa es la fuente **Fredoka** (SIL OFL 1.1).
- Identificador: `com.amadorluengo.serpiente` · Versión actual: **1.0** (código de versión 1) · Android 10 (API 29) o superior · solo `arm64-v8a` · pantalla vertical.
- Creado por Amador Luengo.

## Licencia

Código bajo **Apache License 2.0** (ver [`LICENSE`](LICENSE) y [`NOTICE`](NOTICE)). © 2026 Amador Luengo.
La fuente Fredoka se distribuye con su propia licencia, SIL Open Font License 1.1 ([`fonts/OFL.txt`](fonts/OFL.txt)). El motor Godot es MIT.

## Estructura del repositorio

| Ruta | Qué contiene |
|---|---|
| `main.gd`, `main.tscn`, `game.gd`, `store.gd`, `snake_view.gd`, `snake_draw.gd`, `fruits.gd`, `menu_deco.gd`, `icon.gd`, `fx.gd`, `sfx.gd`, `scenery.gd` | Código y escena del juego (ver [`LEEME.md`](LEEME.md) para el detalle de cada archivo). |
| `art/` | Icono de la app (`icon.svg` y capas adaptativas). |
| `fonts/` | Fredoka y su licencia. |
| `exportar_release.ps1` | Script del PC de desarrollo que exporta los perfiles firmados leyendo la clave de una carpeta **externa** al repositorio. No contiene secretos. |
| `tests/` | Pruebas automáticas y generadores de capturas (no se incluyen en el paquete). |
| `export_presets.cfg` | Perfiles de exportación Android: `Android` (AAB para Google Play), `Android APK` (APK firmada de prueba) y `F-Droid` (APK sin firmar). **No contiene rutas ni contraseñas de claves.** |
| `fastlane/` | Ficha de la tienda en formato Fastlane (textos, icono, capturas, novedades) para F-Droid. Lleva un `.gdignore` para que Godot no la importe. |
| [`FDROID.md`](FDROID.md) | Plan y notas para el catálogo oficial de F-Droid. |

No se suben: `.godot/`, `android/` (plantilla Gradle, se regenera), `build/`, `screens/`, ni claves de firma (ver `.gitignore`).

## Ejecutar en el PC

1. Abre **Godot 4.7.2** → Importar → `project.godot`.
2. Pulsa **F5**. El ratón hace de dedo.

Pruebas automáticas (deben terminar con «0 fallos»):

```
godot --headless --path . --script res://tests/run_tests.gd
```

## Compilar la APK sin firmar (herramientas libres, sin pasos de Google Play)

Requisitos: **Godot 4.7.2** con sus **plantillas de exportación** (oficiales o compiladas desde el código fuente de Godot), **JDK 17** y **Android SDK** (plataforma 36, build-tools 36). En Godot: *Editor → Ajustes del editor → Exportar → Android* para indicar las rutas del SDK y del JDK (o definir `ANDROID_HOME`).

```bash
git clone https://github.com/aleppk/serpiente-tropical.git
cd serpiente-tropical

# 1) Plantilla de compilación Gradle de Android (equivale a Proyecto → Instalar plantilla de compilación de Android)
mkdir -p android/build
unzip -q ~/.local/share/godot/export_templates/4.7.2.stable/android_source.zip -d android/build
printf '4.7.2.stable' > android/.build_version
touch android/build/.gdignore

# 2) Importar recursos y exportar con el perfil "F-Droid" (APK sin firmar)
mkdir -p build
godot --headless --path . --import
godot --headless --path . --export-release "F-Droid" build/Serpiente_1.0_fdroid.apk
```

En Windows la ruta de las plantillas es `%APPDATA%\Godot\export_templates\4.7.2.stable\` (o `editor_data\export_templates\` en Godot portable).

## Firma (sin secretos en el repositorio)

El perfil `F-Droid` sale sin firmar. Para publicar en Google Play, el perfil `Android` está marcado como firmado **sin guardar ninguna ruta de clave**: Godot toma la clave de variables de entorno que defines tú, fuera del repositorio:

```powershell
$env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH     = 'C:\ruta\segura\serpiente-release.keystore'
$env:GODOT_ANDROID_KEYSTORE_RELEASE_USER     = 'alias'
$env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = '…'   # nunca en un archivo del repositorio
godot --headless --path . --export-release "Android" build/Serpiente_1.0.aab
```

El `.gitignore` impide subir `*.keystore`, `*.jks`, `keystore.properties`, `*_CLAVE_PUBLICACION/` y `export_credentials.cfg`.

## Estado en F-Droid

Preparado para el catálogo oficial: código libre (Apache-2.0), sin servicios de Google, sin rastreo, perfil de exportación sin firmar y ficha Fastlane. Falta cumplir los **3 meses de historial público** y verificar la receta de compilación de Godot. Ver [`FDROID.md`](FDROID.md).

## Privacidad

No se recoge ni se envía ningún dato. Los récords y los ajustes se guardan en `user://` (almacenamiento privado de la app).