# Ritmo

MVP web musical mobile-first en Flask + SQLite. La interfaz se inspira en las aplicaciones modernas de streaming (navegación lateral, biblioteca, carátulas y reproductor persistente) y mantiene una identidad propia.

## Requisitos

- Python 3.10 o posterior
- Flask (incluido en `requirements.txt`)
- Conexión a internet para cargar las pistas de demostración CC0 desde Wikimedia Commons

## Ejecutar en Windows

Los comandos relativos de abajo requieren que PowerShell esté situado en la carpeta del proyecto. Si estás en otra carpeta (por ejemplo `C:\Windows\System32`), puedes iniciar la aplicación desde cualquier ubicación con la ruta completa:

```powershell
& "C:\Users\jeck2\OneDrive\Desktop\ProgramacionMovil\.venv\Scripts\python.exe" "C:\Users\jeck2\OneDrive\Desktop\ProgramacionMovil\app.py"
```

La app guarda la base de datos y la clave local en `ProgramacionMovil\instance`, aunque la ejecutes desde otra carpeta.

También puedes cambiar primero a la carpeta del proyecto:

```powershell
Set-Location "C:\Users\jeck2\OneDrive\Desktop\ProgramacionMovil"
python -m venv .venv
.venv\Scripts\Activate.ps1
python -m pip install -r requirements.txt
python app.py
```

Abre <http://127.0.0.1:5000>. La base de datos y una clave de sesión local se crean automáticamente bajo `instance/`.

Para producción configura `APP_ENV=production` y un `SECRET_KEY` aleatorio de un gestor de secretos; sirve Flask mediante un WSGI de producción sobre HTTPS y conserva el archivo SQLite en almacenamiento persistente.

El catálogo inicial y sus fichas de licencia se documentan en [docs/media-licenses.md](docs/media-licenses.md). Las canciones necesitan conexión y compatibilidad Ogg/Vorbis del navegador.

## Aplicación nativa Android, iOS y Windows

El cliente Flutter está en `flutter_app/` y comparte las cuentas, canciones y playlists del servidor Python. La web sigue disponible en el puerto 5000.

### Ejecutar en Windows

Abre dos ventanas de PowerShell desde la carpeta del proyecto.

En la primera inicia el servidor

```powershell
& .\.venv\Scripts\python.exe app.py
```

En la segunda inicia el cliente con el SDK local

```powershell
Set-Location flutter_app
..\.tools\flutter\bin\flutter.bat --no-version-check pub get
..\.tools\flutter\bin\flutter.bat --no-version-check run -d windows
```

La primera ejecución puede tardar mientras Flutter prepara su comando local.

Windows necesita Visual Studio con el desarrollo de escritorio en C++. VS Code por sí solo no compila el ejecutable.

### Android

Con Android SDK y un emulador instalado, inicia el mismo servidor y ejecuta desde `flutter_app`

```powershell
..\.tools\flutter\bin\flutter.bat --no-version-check devices
..\.tools\flutter\bin\flutter.bat --no-version-check run -d ID_DEL_DISPOSITIVO
```

Si hay varios dispositivos, sustituye `android` por el identificador mostrado en devices. El emulador Android usa por defecto el puente hacia el servidor local. Para otro servidor accesible, agrega `--dart-define=API_BASE_URL=https://tu-servidor`.

### iOS

En un Mac con Xcode y Flutter instalados, abre `flutter_app` y ejecuta

```bash
flutter pub get
flutter devices
flutter run -d ID_DEL_DISPOSITIVO --dart-define=API_BASE_URL=https://tu-servidor
```

La compilación y firma iOS requieren macOS. Para un simulador con Flask en el mismo Mac se puede usar `http://127.0.0.1:5000` como URL del servidor.

### Validación

```powershell
.\.venv\Scripts\python.exe -m unittest discover -s tests -v
```

Desde `flutter_app`, ejecuta `flutter analyze` y `flutter test`. La reproducción necesita conexión a las fuentes del catálogo y compatibilidad de audio del dispositivo. Las fuentes y licencias figuran en `docs/media-licenses.md`.

La guía adjunta se aplicó al desarrollo incremental de Ritmo. Se mantuvo Flask/SQLite como servicio compartido. No se creó un proyecto Firebase ni se publicó la aplicación en tiendas.
