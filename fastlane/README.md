# fastlane/ · Ficha de la tienda (formato Fastlane)

F-Droid (y otras tiendas como IzzyOnDroid) leen de aquí el nombre, las descripciones, el icono, las capturas y las novedades de cada versión. No hace falta tener Fastlane instalado: es solo una estructura de carpetas.

```
metadata/android/
├── es-ES/                     ← idioma principal
│   ├── title.txt              nombre de la app
│   ├── short_description.txt  resumen (máx. 80 caracteres, sin punto final)
│   ├── full_description.txt   descripción completa
│   ├── changelogs/1.txt       novedades del versionCode 1 (1.0)
│   └── images/
│       ├── icon.png           icono 512×512
│       ├── featureGraphic.png gráfico 1024×500
│       └── phoneScreenshots/  capturas de teléfono (1.png … 6.png)
└── en-US/                     ← textos en inglés (las imágenes se toman de es-ES si faltan)
```

En cada versión nueva: sube `version/code` en `export_presets.cfg` y añade `changelogs/<versionCode>.txt` en cada idioma.