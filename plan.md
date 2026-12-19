# Plan técnico de Ritmo

## Arquitectura

Ritmo conserva la web Flask y añade un cliente Flutter para Android, iOS y Windows. Flask sirve la API y comparte la base SQLite con la web. Los medios se reproducen desde las fuentes indicadas en el catálogo.

## Herramientas del curso

- Flutter/Dart permite compilar una interfaz Material 3 para las tres plataformas.
- Material 3 aporta controles adaptativos con la paleta oscura y esmeralda de Ritmo.
- Python, Flask y SQLite proporcionan la aplicación de servidor y la persistencia existente.

El cliente usa http para las solicitudes, audioplayers para el audio y flutter_secure_storage para conservar la sesión local.

## Módulos

- `app.py` mantiene la web y el ciclo de la aplicación.
- `api.py` expone catálogo, sesión, biblioteca, playlists y perfil.
- `database.py` y `auth.py` conservan los datos y las cuentas existentes.
- `flutter_app/lib/main.dart` contiene las pantallas y navegación.
- `flutter_app/lib/models.dart` define canciones y playlists.
- `flutter_app/lib/ritmo_api.dart` conecta el cliente con Flask.
- `flutter_app/lib/ritmo_controller.dart` coordina estado, biblioteca y reproducción.
- `flutter_app/android`, `ios` y `windows` alojan los proyectos de plataforma.

## Contrato y datos

La sesión se consulta en `GET /api/v1/session`. Registro, entrada y salida reutilizan las rutas de la web. El catálogo está en `GET /api/v1/songs?q=`. La biblioteca se consulta en `GET /api/v1/library`. Las operaciones de favoritos, creación, edición y eliminación de playlists se realizan bajo `/api/v1`. El perfil se actualiza con `POST /api/v1/me`.

SQLite contiene users, songs, favorites, playlists y playlist_songs. Una canción puede pertenecer a varias playlists. Los cambios se reflejan en ambos clientes. Las rutas de biblioteca operan sobre la cuenta actual.

## Audio

El catálogo inicial contiene grabaciones CC0 alojadas en Wikimedia Commons. La reproducción depende de la conexión y del soporte de Ogg de cada plataforma. El cliente conserva la cola al navegar. El audio en segundo plano y la descarga offline quedan fuera del MVP. Las fuentes se documentan en docs/media-licenses.md.

## Validación

Comprobar respuestas y flujos de la web/API local, análisis Dart, navegación, controles de audio y biblioteca en dispositivos disponibles. Windows requiere Visual Studio con herramientas C++ de escritorio. Android requiere Android SDK y un dispositivo o emulador. iOS requiere macOS y Xcode para compilar y firmar. La URL del servidor se configura con API_BASE_URL. El despliegue público y la publicación en tiendas requieren infraestructura y cuentas del titular.
