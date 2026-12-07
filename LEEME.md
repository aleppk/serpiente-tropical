# Serpiente Tropical (v1.0)

Juego de la serpiente para Android hecho con **Godot 4.7.2** y **GDScript**. Todo se dibuja y se sintetiza por código
(no hay imágenes ni archivos de audio; solo la fuente Fredoka, licencia SIL OFL). Mismo estilo tropical que Merge Isla.

- Identificador: `com.amadorluengo.serpiente` · versión 1.0 (código 1) · solo arm64-v8a · permiso de vibración · target SDK 36.

## Cómo se juega
- **Desliza el dedo** en cualquier punto de la pantalla para girar (umbral de 30 px). En PC: flechas o WASD.
- Come frutas: **+10 puntos** y la serpiente crece y va más rápida.
- Cada 5 frutas aparece una **estrella dorada** que caduca (anillo que se vacía): **+50 puntos**.
- Si sales de la app, el juego se pausa solo. Botón «atrás» de Android: pausa / reanuda / vuelve al menú.
- Teclas en PC: `Espacio`, `P` o `Esc` pausan; `1`, `2`, `3` eligen modo en el menú; `Espacio` repite tras perder.

### Modos
| Modo | Reglas |
| --- | --- |
| Clásico | Las paredes matan. |
| Sin paredes | Sales por un lado y apareces por el contrario (borde punteado). Solo mueres si te muerdes. |
| Contrarreloj | 60 segundos, con paredes. Gana quien más puntos haga. |

Los récords (uno por modo) y los ajustes de sonido y vibración se guardan en `user://serpiente.cfg`.

## Archivos
| Archivo | Qué hace |
| --- | --- |
| `game.gd` | Lógica pura (sin interfaz): cuadrícula 15×25, pasos, cola de giros (máx. 2, sin giro de 180°), comida, fruta especial, modos, velocidad y semilla para pruebas. |
| `store.gd` | Guarda y carga récords y ajustes (ConfigFile). |
| `main.gd` + `main.tscn` | Menú, partida (paso fijo con dibujo interpolado), HUD, pausa, fin de partida, entrada táctil y teclado. |
| `snake_view.gd` | Tablero: cuadrícula, paredes o borde punteado, frutas y serpiente. |
| `snake_draw.gd` | Dibujo de la serpiente: cuerpo con degradado y manchas, cabeza con ojos y lengua. |
| `fruits.gd` | Frutas dibujadas por código: manzana, naranja, piña y estrella dorada. |
| `menu_deco.gd` | Serpiente ondulante del menú. |
| `scenery.gd` | Fondo tropical animado (de Merge Isla). |
| `fx.gd` | Partículas y textos flotantes «+10». |
| `sfx.gd` | Sonidos sintetizados en tiempo real. |
| `icon.gd` | Iconos dibujados por código (pausa, sonido, vibración…). |
| `art/` | Icono de la app: `icon.svg` y las capas adaptativas (fondo, primer plano, monocromo). |
| `fonts/` | Fredoka + `OFL.txt`. |
| `tests/run_tests.gd` | Pruebas automáticas sin ventana. No se incluyen en el paquete. |
| `tests/capture.gd` | Genera capturas en `screens/` (necesita ventana). |
| `export_presets.cfg` | Tres perfiles de Android con compilación Gradle y **sin rutas de claves** (la firma se pasa por variables de entorno): «Android» (AAB para Google Play), «Android APK» (APK de prueba firmada) y «F-Droid» (APK sin firmar, para F-Droid o para compilar con herramientas libres). |
| `exportar_release.ps1` | Script que exporta los dos perfiles con la clave de publicación (lee la contraseña de `..\Serpiente_CLAVE_PUBLICACION\LEEME_CLAVE.txt`). |
| `android/` | Plantilla de compilación Gradle de Android (Godot 4.7.2). Se puede regenerar; `android/build/` no hace falta guardarla. |
| `tests/store_shots.gd` | Genera las capturas de la ficha de Play a 1080 × 1920 (necesita ventana). |

## Pruebas
```
godot --headless --path . --script res://tests/run_tests.gd
```
Cubren movimiento, crecimiento, rechazo del giro de 180°, cola de giros, paredes, modo sin paredes, choque con el
cuerpo, comida que nunca cae sobre la serpiente, velocidad, fruta especial, contrarreloj, determinismo, guardado y
la interfaz (con un jugador automático).

## Generar el AAB y la APK de publicación (Windows)

La versión 1.0 (código 1) se exporta con compilación **Gradle** y se firma con una clave de publicación propia.

- **Clave:** `C:\Users\alepp\OneDrive\Documentos\Juegos\Serpiente_CLAVE_PUBLICACION\serpiente-release.keystore` (alias `serpiente`). La contraseña está en `LEEME_CLAVE.txt` de esa misma carpeta. **Haz una copia de seguridad fuera de este PC: sin la clave no se pueden publicar actualizaciones** (salvo reseteo de la clave de subida con Google Play App Signing).
- **Paquetes de salida:** `build/Serpiente_1.0.aab` (para subir a Play Console) y `build/Serpiente_1.0.apk` (para instalar en el móvil y probar).
- **Antes de cada nueva subida a Play**, sube el código de versión (`version/code`) en `export_presets.cfg` en los dos perfiles (y `version/name` si cambia, también `config/version` en `project.godot`). Cada subida necesita un código mayor que el anterior.

Con el entorno ya preparado en el PC (Godot portable, SDK de Android y JDK 17):
```powershell
cd 'C:\Users\alepp\OneDrive\Documentos\Juegos\Serpiente'
.\exportar_release.ps1
```
Equivale a ejecutar, con las variables de entorno `GODOT_ANDROID_KEYSTORE_RELEASE_PATH`, `GODOT_ANDROID_KEYSTORE_RELEASE_USER` y `GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD` definidas:
```powershell
& 'C:\workspace\godot-portable\godot_console.exe' --headless --path . --export-release 'Android' build/Serpiente_1.0.aab
& 'C:\workspace\godot-portable\godot_console.exe' --headless --path . --export-release 'Android APK' build/Serpiente_1.0.apk
```
La primera compilación con Gradle tarda 5-10 minutos por paquete. El script cierra al terminar los procesos `godot_console` y `java` (Gradle deja un demonio abierto que cuelga la consola).

Problemas conocidos al compilar:
- `android/build/` debe contener un archivo vacío `.gdignore`; si no, Godot importa los recursos de la plantilla y Gradle falla («The file name must end with .xml or .png»). Ya está puesto.
- Compilar dentro de OneDrive puede bloquear carpetas y hacer fallar `:clean`. Si pasa, copia el proyecto a una carpeta fuera de OneDrive (por ejemplo `C:\workspace\serpiente_apkbuild`), compila allí y copia el resultado a `build/`.
- El APK pasa por el análisis «lint» de Gradle, que descarga unos .jar y a veces falla con `bad_record_mac`. El AAB no lo ejecuta. Para el APK se desactivó `checkReleaseBuilds` en el `android/build/build.gradle` de la copia de compilación, solo para generarlo.

Comprobaciones recomendadas del resultado (JDK 17 y SDK de Android 36.1.0):
```powershell
& 'C:\Program Files\Microsoft\jdk-17.0.21.21-hotspot\bin\jarsigner.exe' -verify -verbose:summary -certs build\Serpiente_1.0.aab
& 'C:\workspace\android-sdk\build-tools\36.1.0\apksigner.bat' verify --verbose --print-certs build\Serpiente_1.0.apk
& 'C:\workspace\android-sdk\build-tools\36.1.0\aapt2.exe' dump badging build\Serpiente_1.0.apk
```

**La APK de publicación no se instala encima de la APK de depuración 0.1** (la firma es distinta): desinstala antes la versión de prueba del móvil.

## Material de Google Play

Está en `..\Serpiente_PlayStore\playstore\`: icono, imagen destacada, capturas, ficha con textos y cuestionarios (`ficha.md`), política de privacidad (`politica_privacidad.html`, pensada para `https://amadorluengo.com/serpiente/privacidad/`), notas técnicas (`notas_publicacion.md`) y el manual para Claude (`INSTRUCCIONES_CLAUDE_PLAY_CONSOLE.md`).

## Exportar una APK de depuración (opcional)
Sirve para probar rápido sin la clave de publicación (no vale para Google Play):
```powershell
& 'C:\workspace\godot-portable\godot_console.exe' --headless --path 'C:\Users\alepp\OneDrive\Documentos\Juegos\Serpiente' --export-debug 'Android APK' build/Serpiente_debug.apk
```

## Pendiente / sin verificar
- Probar en un móvil real: control táctil, vibración, sonido y márgenes de pantalla.
- Ajustar velocidad y dificultad tras jugar.
