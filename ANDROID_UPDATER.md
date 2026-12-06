# Actualizaciones Android desde la aplicación

El actualizador consulta la API de GitHub y descarga el APK con `HTTPRequest.download_file` a `user://updates/superrazer.apk`, dentro del almacenamiento privado de la aplicación. No requiere permiso amplio de almacenamiento ni pide permisos al iniciar el juego. El permiso `INTERNET` se declara en el APK y Android no lo muestra como diálogo de permiso durante la ejecución.

Antes de iniciar el instalador, el puente Android comprueba que el archivo sea del paquete `com.angelonmx.superrazer` y que su firma coincida con la app instalada. Luego expone el APK por una URI `content://` concedida solo para lectura y abre el instalador del sistema. Android exige que la persona confirme la instalación. En Android 8 y posterior, `REQUEST_INSTALL_PACKAGES` habilita a la app a solicitar esa operación; la persona autoriza Super Razer como origen de instalación en Ajustes solo al actualizar y si el sistema lo requiere. La app no instala silenciosamente.

En los tags de release `vMAJOR.MINOR.PATCH`, el workflow actualiza el nombre de versión de Godot y el `versionCode` Android con un entero creciente derivado del tag. El actualizador consulta `application/config/version`, así que, tras instalar una release, deja de ofrecer la misma versión.

Godot 4.7 admite invocar clases Android desde GDScript mediante `JavaClassWrapper`. Godot `HTTPRequest` puede guardar la respuesta directamente en un archivo, seguir redirecciones y exponer los bytes descargados para una barra de progreso.

## Fuentes consultadas

- Godot, integración con APIs Android y `JavaClassWrapper`: https://docs.godotengine.org/en/stable/tutorials/platform/android/javaclasswrapper_and_androidruntimeplugin.html
- Godot, referencia `HTTPRequest`: https://docs.godotengine.org/en/stable/classes/class_httprequest.html
- Android, `PackageManager.canRequestPackageInstalls()` y `REQUEST_INSTALL_PACKAGES`: https://developer.android.com/reference/android/content/pm/PackageManager#canRequestPackageInstalls%28%29
- Android, acciones `ACTION_INSTALL_PACKAGE` y `ACTION_MANAGE_UNKNOWN_APP_SOURCES`: https://developer.android.com/reference/android/content/Intent#ACTION_INSTALL_PACKAGE y https://developer.android.com/reference/android/content/Intent#ACTION_MANAGE_UNKNOWN_APP_SOURCES

## Audio real evaluado

- «Car 1», de Yaroslav_Novikov, es una grabación de auto en movimiento publicada como CC0 en OpenGameArt: https://opengameart.org/content/car-1-1. El archivo original `car1.wav` es estéreo, PCM de 48 kHz y 14,85 s; encaja como paso de tráfico, no como bucle de motor.
- «Generic V8 Engine Sound», de DerMeehdrescher, ofrece dos bucles cortos de aceleración/desaceleración, pero su licencia es CC BY-SA 4.0 y requiere atribución: https://opengameart.org/content/generic-v8-engine-sound. Los recursos del juego que se incorporen conservarán su licencia y atribución en `NOTICE`.

Los WAV maestros del V8 se conservan sin cambios en `source_audio/`; el juego usa copias Ogg Vorbis comprimidas en `game/audio/engine/` para no exportar audio PCM sin comprimir como recurso de runtime.
