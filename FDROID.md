# Serpiente Tropical en F-Droid

Estado: **preparado, pendiente de plazo**. No se ha enviado nada a F-Droid.

## Cumplimiento de la política de inclusión

| Requisito | Estado |
|---|---|
| Código libre con licencia OSI | ✅ Apache-2.0 (fuente Fredoka: SIL OFL 1.1; motor Godot: MIT) |
| Sin SDK privativos | ✅ Ninguno: ni Play Services, ni Firebase, ni anuncios, ni analítica |
| Compilación por línea de comandos | ✅ `godot --headless --export-release "F-Droid"` (ver `README.md`) |
| Versión identificable | ✅ Etiqueta `v1.0` (`version/code` 1 en `export_presets.cfg`) |
| Identificador propio | ✅ `com.amadorluengo.serpiente` |
| Ficha Fastlane | ✅ `fastlane/metadata/android/es-ES` y `en-US` |
| Recursos con licencia libre | ✅ Todo generado por código; fuente Fredoka con OFL |
| Anti-Features previsibles | Ninguna (sin Internet, sin cuentas, sin compras) |
| 3 meses de historial público | ⏳ Cuenta desde el primer commit público |

## El punto delicado: Godot

F-Droid no admite binarios precompilados. Para un proyecto Godot, la receta debe **compilar Godot y sus plantillas de exportación de Android desde el código fuente** de la versión 4.7.2 (etiqueta `4.7.2-stable` de `github.com/godotengine/godot`) y después exportar el proyecto. Es una compilación larga (decenas de minutos) y exige un servidor de compilación con SCons, JDK 17, Android SDK y NDK.

Esquema de la receta (**sin probar todavía en el servidor de F-Droid**; hay que validarlo con `fdroid build` en Linux antes del merge request):

1. Obtener el código de Godot 4.7.2 (srclib).
2. Compilar el editor: `scons platform=linuxbsd target=editor`.
3. Compilar las plantillas de Android: `scons platform=android target=template_release arch=arm64 generate_android_binaries=yes` (genera `android_source.zip` con la biblioteca del motor).
4. Instalar las plantillas en `~/.local/share/godot/export_templates/4.7.2.stable/`.
5. Preparar la plantilla Gradle del proyecto (descomprimir `android_source.zip` en `android/build`, escribir `android/.build_version`, crear `android/build/.gdignore`).
6. `godot --headless --path . --import` y `godot --headless --path . --export-release "F-Droid" build/Serpiente_1.0_fdroid.apk`.

Lo que **ya está resuelto en este repositorio**: perfil de exportación `F-Droid` **sin firmar** y sin rutas de claves; `fastlane/` con `.gdignore` (para que Godot no empaquete las capturas); `.gitignore` que excluye la plantilla `android/`, `.godot/` y `build/`.

## Borrador de metadatos para `fdroiddata`

Archivo: `metadata/com.amadorluengo.serpiente.yml`

```yaml
Categories:
  - Games
License: Apache-2.0
AuthorName: Amador Luengo
WebSite: https://amadorluengo.com
SourceCode: https://github.com/aleppk/serpiente-tropical
IssueTracker: https://github.com/aleppk/serpiente-tropical/issues
Changelog: https://github.com/aleppk/serpiente-tropical/tree/main/fastlane/metadata/android/es-ES/changelogs

AutoName: Serpiente Tropical

RepoType: git
Repo: https://github.com/aleppk/serpiente-tropical.git

Builds:
  - versionName: '1.0'
    versionCode: 1
    commit: v1.0
    output: build/Serpiente_1.0_fdroid.apk
    # sudo/srclibs/prebuild/build: ver «El punto delicado: Godot» (por completar y probar)

AutoUpdateMode: Version
UpdateCheckMode: Tags
CurrentVersion: '1.0'
CurrentVersionCode: 1
```

## Firma y actualizaciones entre canales

- F-Droid firma con su propia clave. La versión de **Google Play** (con «Firma de apps de Google Play») lleva la clave de Google: **no son intercambiables**. Quien cambie de canal tendrá que desinstalar y perderá la partida local.
- Una compilación reproducible (`Binaries:` + `AllowedAPKSigningKeys`) no es viable mientras Play firme con la clave de Google.

## Lista de comprobación antes de enviar

- [ ] Repositorio público con historial desde el primer commit.
- [ ] Fecha más temprana: **3 meses después del primer commit público**.
- [ ] Etiqueta por versión y `changelogs/<versionCode>.txt`.
- [ ] Receta de Godot probada con `fdroid build` en Linux.
- [ ] Merge request en `fdroiddata`.