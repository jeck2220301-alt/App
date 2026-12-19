# Especificación funcional — Ritmo

> **Fase 1 — El qué.** La versión web Python/Flask ya está implementada. El usuario solicitó desarrollar la extensión Flutter para Android, Windows e iOS siguiendo la guía incremental.

## 1. Objetivo y alcance

Ritmo es una experiencia musical en español con tema oscuro, disponible como web adaptable y cliente Flutter para Android, Windows de escritorio e iOS. Las apps nativas reutilizan las funciones de cuenta, catálogo, audio, favoritos y playlists de la web mediante una API Python compartida.

### Plataformas

- **Web:** aplicación Flask existente, conserva su interfaz web y comparte el backend y SQLite con las apps.
- **Android:** app Flutter instalable en teléfonos y tabletas Android.
- **iOS:** app Flutter para iPhone y, de forma adaptable, iPad.
- **PC:** aplicación Flutter de escritorio para Windows 10/11.
- Una sola interfaz Flutter se adapta a móvil y escritorio con navegación lateral en ventanas amplias y navegación inferior en móvil. La interfaz conserva la dirección visual original Ritmo y no copia logotipos ni recursos de Tidal.

### Incluido

- Registro, inicio y cierre de sesión con correo y contraseña.
- Catálogo público con carátula, título, artista, duración y género.
- Búsqueda reactiva por título y artista.
- Reproductor persistente durante la navegación interna, con reproducir/pausar, anterior/siguiente, progreso seekable, volumen y silencio.
- Favoritos y playlists propias (crear, ver, renombrar, eliminar; añadir y quitar canciones).
- Perfil básico con correo y nombre visible editable.
- Diseño adaptable e instalación PWA básica.
- En el cliente multiplataforma: mismo acceso de cuenta y mismos datos web/nativo en Android, iOS y Windows.
- Organización visual tipo app musical de streaming según la referencia adjunta: navegación lateral en pantallas amplias, búsqueda superior, secciones de música y reproductor fijo inferior. La identidad visual, logo, textos y recursos serán propios de Ritmo.

### Fuera del MVP

Carga de canciones por usuarios, edición administrativa del catálogo, suscripciones o pagos, contenido social, recomendaciones, letras, ecualizador, cola editable, reproducción offline/descargas, autenticación social, recuperación de contraseña por flujo propio y perfiles públicos. La disponibilidad de recuperación del proveedor de autenticación podrá usarse solo si se acuerda incluir el flujo en la UX.

## 2. Actores

- **Visitante:** explora y busca el catálogo y puede iniciar reproducción. Si intenta guardar contenido, se le solicita iniciar sesión.
- **Usuario autenticado:** realiza las acciones de visitante y administra favoritos, playlists y su perfil.
- **Administrador/editor del catálogo (operación interna):** prepara y publica metadatos y archivos con licencia mediante herramientas del proyecto/proveedor; no es un rol ni una pantalla del MVP.
- **Servidor de aplicación:** Flask gestiona la web actual y, en la extensión nativa, una API JSON versionada para el cliente Flutter. La identidad y autorización se verifican en el servidor; los recursos privados solo se consultan para el usuario autenticado.
- **Usuario de app nativa:** utiliza la app Flutter, se autentica y administra sus datos mediante la API; la sesión se conserva en almacenamiento seguro del dispositivo.

## 3. Historias de usuario y criterios de aceptación

### Autenticación

- **US-01 Registro:** como visitante quiero crear una cuenta con correo, contraseña y nombre visible para conservar mis datos. Aceptación: campos obligatorios validados; correo con formato válido; contraseña de al menos 8 caracteres; éxito lleva al catálogo con sesión iniciada; correo ya usado y errores se explican sin filtrar detalles internos.
- **US-02 Ingreso:** como usuario registrado quiero iniciar sesión con correo y contraseña. Aceptación: las credenciales válidas abren la sesión y vuelven a la pantalla prevista; las inválidas muestran un mensaje neutral y permiten reintentar.
- **US-03 Salida:** como usuario quiero cerrar sesión. Aceptación: la sesión termina, se limpia el estado privado visible y la navegación vuelve al catálogo público.
- **US-04 Acceso a funciones privadas:** como visitante, al guardar favorito o playlist quiero entender que necesito cuenta. Aceptación: no se confirma una escritura; se ofrece acceso a registro/inicio de sesión preservando el destino cuando sea posible.

### Catálogo, búsqueda y reproducción

- **US-05 Explorar:** como visitante quiero ver canciones en el catálogo para escoger qué escuchar. Aceptación: cada elemento muestra carátula (o sustituto), título, artista, duración, género y acción reproducir; estados de carga, catálogo vacío y error están definidos.
- **US-06 Buscar:** como visitante quiero filtrar por título o artista mientras escribo. Aceptación: búsqueda sin distinguir mayúsculas/minúsculas, elimina espacios al principio/final, actualiza el resultado sin recargar y tiene estado sin coincidencias; limpiar la consulta restaura el catálogo.
- **US-07 Reproducir:** como visitante quiero controlar la pista actual desde un reproductor persistente. Aceptación: iniciar audio requiere gesto; play/pause refleja el estado real; barra de progreso permite buscar dentro de la duración disponible; volumen y mute funcionan; siguiente/anterior recorren el orden actual del catálogo y se desactivan o gestionan el límite del recorrido de forma coherente; la navegación interna no desmonta el reproductor.
- **US-08 Error de pista:** como oyente quiero recibir una explicación cuando el audio no está disponible. Aceptación: el reproductor informa el error, detiene la pista fallida y permite volver a intentar o seleccionar otra; la app no aparenta estar reproduciendo.

### Favoritos y playlists

- **US-09 Favorito:** como usuario autenticado quiero añadir o quitar una canción de favoritos. Aceptación: la acción se puede alternar desde catálogo y detalle/reproductor si allí se ofrece; el estado persiste al volver a iniciar sesión; una misma canción aparece como máximo una vez.
- **US-10 Crear playlist:** como usuario quiero crear una playlist con nombre. Aceptación: nombre obligatorio, recortado, 1–60 caracteres; nombre vacío o inválido se rechaza; al éxito la lista aparece en “Mi música”.
- **US-11 Administrar playlist:** como usuario quiero ver, renombrar y eliminar mis playlists y añadir/quitar canciones. Aceptación: solo el propietario accede; los duplicados no se añaden; quitar una canción no elimina la canción del catálogo; eliminar requiere confirmación y elimina sus relaciones, sin borrar canciones ni archivos.
- **US-12 Perfil:** como usuario quiero ver mi correo y editar el nombre visible. Aceptación: correo se muestra como dato de identidad no editable; nombre visible usa las mismas reglas de longitud que nombre de playlist y persiste.

## 4. Pantallas, entradas y salidas

| Pantalla/área | Acceso | Entradas principales | Salidas y estados |
|---|---|---|---|
| Catálogo / Inicio | Público | Consulta de búsqueda; selección de canción; acción favorito/playlist | Inicio estilo streaming con carruseles/filas de canciones y álbumes; resultados filtrados; acción de reproducción; carga, vacío, error y sin coincidencias |
| Registro | Público | Nombre visible, correo, contraseña, confirmación de contraseña | Cuenta creada y sesión iniciada; errores de validación, correo existente o proveedor |
| Iniciar sesión | Público | Correo, contraseña | Sesión iniciada; credenciales inválidas, red o proveedor no disponible |
| Mi música | Autenticado | Selección de favoritos o playlist; nueva playlist | Playlists propias, acceso a favoritos, listas vacías y acciones de gestión |
| Playlist | Autenticado/propietario | Nombre al crear/renombrar; canción a añadir/quitar; confirmar eliminación | Metadatos y canciones; vacío; feedback de guardado/error; confirmación antes de borrar |
| Perfil | Autenticado | Nombre visible | Correo, nombre actual y confirmación/error de actualización |
| Reproductor global | Público | play/pause, pista anterior/siguiente, progreso, volumen/mute | Portada y metadatos de pista, estado, duración/progreso y error. En móvil puede ser barra compacta expandible; permanece al navegar |
| Cliente Flutter (Android/iOS/Windows) | Público/autenticado | Las mismas entradas de las pantallas web, además de permisos de red y almacenamiento seguro de sesión | Las mismas vistas, controles y mensajes de la web adaptados a patrones táctiles y de escritorio; carga, sin red, sesión vencida y medio no compatible |

Navegación base: Catálogo, Buscar (puede ser el mismo catálogo con foco en búsqueda), Mi música/Playlists y Perfil. En escritorio la navegación se presenta en barra lateral y búsqueda arriba; en móvil se adapta a navegación compacta/inferior. El reproductor global permanece fijo en el borde inferior. Las rutas privadas redirigen a acceso con retorno previsto.

## 5. Reglas de negocio

1. El catálogo solo contiene canciones publicadas y con metadatos válidos. El orden inicial es título ascendente (sin distinguir mayúsculas/minúsculas); los empates se ordenan por artista y luego por ID estable. Anterior/siguiente recorren ese mismo orden.
2. Duración se almacena en segundos enteros y se presenta como `m:ss`. La duración declarada puede contrastarse con los metadatos del archivo al publicar.
3. La búsqueda considera título y nombre de artista. Género no participa en búsqueda salvo cambio aprobado.
4. Sin cuenta se puede leer catálogo público y reproducir las pistas autorizadas. Escrituras y vistas de colecciones personales requieren identidad autenticada.
5. Cada usuario tiene una colección de favoritos sin duplicados y playlists privadas. Una canción puede pertenecer a varias playlists del mismo usuario.
6. Eliminar una playlist borra sus relaciones con canciones; nunca borra la entidad global de canción ni archivos compartidos.
7. Siguiente/anterior siguen el orden del catálogo que se está mostrando. Al llegar al extremo, no se avanza (sin repetición ni aleatorio en MVP). Una pista no se inicia automáticamente después de otra si el navegador impide la reproducción; en general el usuario inicia la primera pista por gesto.
8. El reproductor mantiene pista y posición mientras la app sigue en la misma sesión de página. No se garantiza restaurar la posición después de cerrar/recargar el navegador.
9. Las playlists no admiten canciones borradas o no publicadas; si una pista deja de estar disponible, se muestra como no disponible y no se intenta reproducir.
10. Toda canción, carátula y atribución publicada debe tener autorización documentada.

## 6. Modelo conceptual de datos

- **User:** ID, correo único, hash de contraseña, nombre visible y fecha de creación.
- **Session (propuesta):** sesión Flask compartida como mecanismo de acceso. El cliente conserva la cookie en el almacenamiento seguro del dispositivo y la elimina al salir.
- **Song:** ID estable, título, artista, duración en segundos, género, URL de audio, carátula opcional, fuente/licencia/atribución y estado de publicación. Catálogo curado de solo lectura desde la app.
- **Favorite:** relación única entre usuario y canción, con fecha de creación.
- **Playlist:** ID, usuario propietario, nombre, fecha de creación/actualización.
- **PlaylistSong:** relación entre playlist y canción, con posición entera asignada por orden de inclusión y fecha de inclusión; unicidad por pareja playlist/canción. El usuario no reordena manualmente en el MVP.

El esquema técnico de tablas, claves foráneas, validación de sesión y estrategia de URLs se define en `plan.md` y debe ser consistente con estas entidades.

## 7. Errores y casos límite

- **Audio faltante, URL inválida o codec no compatible:** mostrar “No se pudo reproducir esta canción”, limpiar el estado de reproducción incorrecto, conservar navegación y permitir otra pista.
- **Canción metadata sin carátula:** usar carátula genérica accesible. Metadata sin título o artista se rechaza durante la publicación del catálogo.
- **Visitante intenta una acción privada:** solicitar autenticación, no perder la canción seleccionada si se puede preservar.
- **Playlist vacía / sin playlists:** mensaje de estado vacío y acción clara para crear o añadir canciones.
- **Sin resultados de búsqueda:** informar que no hubo coincidencias y ofrecer limpiar consulta.
- **Sin conexión o timeout:** conservar pantalla, informar el problema y ofrecer reintento; no declarar éxito de una operación que no se confirmó en el servidor.
- **API no disponible en cliente nativo:** mostrar estado de red y reintentar sin perder el formulario de edición; no mostrar contenido privado almacenado en caché tras cerrar sesión.
- **Token vencido/revocado:** borrar la credencial local segura y dirigir a inicio de sesión; nunca repetir automáticamente una operación de escritura con un token inválido.
- **Error de permiso o sesión expirada:** pedir acceso nuevamente cuando corresponda, sin mostrar datos de otra cuenta.
- **Doble toque / escritura repetida:** evitar duplicar favoritos o canciones dentro de una misma playlist.
- **Pérdida de red durante una escritura:** reintento seguro mediante IDs deterministas o comprobar estado antes de repetir.
- **Cambio de cuenta con el reproductor activo:** limpiar datos personales de UI y refrescar controles privados; puede seguir sonando la pista pública actual, pero no deben mezclarse favoritos de cuentas distintas.
- **Duración desconocida/infinita:** desactivar seek y mostrar progreso indeterminado mientras la pista se prepara; presentar error si nunca queda reproducible.
- **Autoplay bloqueado por el navegador:** conservar la pista seleccionada en pausa y mostrar el control reproducir.

## 8. Criterios globales de aceptación

- Flujos cubiertos en móvil y escritorio sin desbordamiento horizontal, con foco, etiquetas y estados accesibles.
- Un visitante puede buscar y reproducir contenido público; un usuario autenticado puede gestionar datos propios y no puede consultar ni modificar los datos privados de otros.
- Las operaciones muestran resultado confirmado o error recuperable.
- Las funciones fuera del alcance permanecen sin interfaz prometida.
- El cliente Flutter usa el mismo catálogo y datos privados que la web; Android, Windows e iOS tienen el mismo contrato de operaciones.
- Términos del servicio, restricciones geográficas y compatibilidad del medio se revisan antes de publicar archivos reales.

## 9. Límites de la primera app nativa

- Sin binario iOS firmado desde este equipo Windows; su compilación y distribución se hacen en macOS con Xcode.
- Sin publicación en Google Play, App Store o Microsoft Store dentro de esta fase.
- Reproducción prevista mientras la app está abierta. Audio en segundo plano, controles de pantalla bloqueada, Android Auto/CarPlay y modo sin conexión se dejan fuera del primer corte nativo salvo aprobación de cambio.
