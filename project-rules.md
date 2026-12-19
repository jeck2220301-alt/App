# Reglas del proyecto — Ritmo

> **Estado:** base Python/Flask aprobada. El usuario solicitó desarrollar la extensión Flutter siguiendo la guía de trabajo incremental.

## 1. Identidad y propósito

- **Nombre de trabajo:** Ritmo (provisional; se puede cambiar durante la aprobación).
- **Producto:** aplicación web musical básica, adaptable y mobile-first, instalable como PWA.
- **Objetivo:** permitir que las personas se registren e inicien sesión, exploren y busquen canciones, reproduzcan audio, administren playlists y favoritos, y consulten un perfil básico.
- **Audiencia:** oyentes que usan navegadores móviles o de escritorio.
- **Límite del MVP:** catálogo curado por el equipo, reproducción de pistas completas con licencia y controles básicos. No incluye carga de música por usuarios, pagos, recomendaciones, chat, letras, reproducción sin conexión ni panel administrativo.
- **Plataformas propuestas:** conservar la web actual y añadir clientes Flutter para Android, Windows de escritorio e iOS. La compilación y firma de iOS requieren macOS con Xcode; el equipo actual con Windows puede preparar el código y ejecutar Android/Windows, pero no producir el binario iOS localmente.

## 2. Idioma, accesibilidad e identidad visual

- La interfaz y los mensajes visibles al usuario estarán en **español**. La documentación del proyecto también estará en español; nombres técnicos, identificadores y APIs conservarán el inglés cuando sea habitual.
- Tema oscuro predeterminado, con diseño mobile-first y adaptación progresiva a tablet y escritorio.
- Tokens visuales iniciales: fondo `#0F172A`, superficies/tarjetas `#1E293B`, acento esmeralda `#10B981`, texto principal `#F8FAFC` y texto secundario `#94A3B8`.
- Tipografía: Inter, con fuente de reserva del sistema. La carga externa de fuentes no debe impedir el uso de la app.
- Interacciones accesibles por teclado y lector de pantalla; foco visible, etiquetas explícitas, contraste suficiente y objetivos táctiles de al menos 44 × 44 px cuando el espacio lo permita.
- No depender solo del color para indicar estado. Respetar `prefers-reduced-motion` y ofrecer controles accesibles para el audio.

## 3. Principios de Spec-Driven Development

1. La especificación aprobada es el contrato funcional. No se implementan features que no aparezcan en un artefacto aprobado.
2. El orden de trabajo es: Constitución (`project-rules.md`), especificación (`spec.md`), plan técnico (`plan.md`), aprobación explícita, desglose de tareas (`tasks.md`) y recién entonces implementación. Para esta primera entrega el usuario aprobó los cambios a Python y autorizó la implementación.
3. Si cambia el alcance, primero se actualizan y revisan los Markdown afectados. El código no se modifica hasta aprobar ese cambio.
4. Cada requisito debe poder rastrearse a una historia, regla, pantalla, decisión técnica y, más adelante, tarea verificable.
5. Las decisiones pendientes se declaran como supuestos o preguntas; no se convierten silenciosamente en comportamiento de producto.
6. La implementación debe mantenerse dentro del MVP y evitar dependencias, servicios o patrones no aprobados. Stack web/backend aprobado: Python/Flask y SQLite. La extensión nativa implementa Flutter/Dart y API JSON de Flask según la solicitud de desarrollo.

## 4. Estructura objetivo del repositorio

```text
/
├── docs/                 # decisiones y licencias de medios
├── instance/             # base SQLite y secreto local, excluidos de Git
├── static/               # CSS, JavaScript, manifiesto e iconos PWA
├── templates/            # plantillas Jinja
├── app.py                # servidor Flask y rutas
├── database.py           # esquema, conexiones y catálogo inicial
├── auth.py               # autenticación y sesión
├── api.py                # API JSON v1 para clientes nativos
├── flutter_app/          # cliente Android, iOS y Windows
│   ├── lib/
│   ├── android/
│   ├── ios/
│   └── windows/
├── project-rules.md
├── spec.md
├── plan.md
└── tasks.md              # solo después de aprobar las fases 0–2
```

La disposición exacta y los nombres de módulos quedan sujetos al plan técnico aprobado. No crear carpetas vacías como sustituto de trabajo especificado.

## 5. Convenciones

- Módulos Python y funciones: `snake_case`; clases: `PascalCase`; constantes: `UPPER_SNAKE_CASE`. Dart: archivos en `snake_case.dart`, tipos/widgets en `PascalCase` y variables/métodos en `lowerCamelCase`.
- Plantillas Jinja en `snake_case.html`; CSS con nombres descriptivos; IDs/selectores JS consistentes en `kebab-case`.
- Separar rutas, validación, consultas SQLite y presentación; usar funciones pequeñas con responsabilidad clara.
- Mantener SQL parametrizado y no colocar credenciales o lógica de autorización en JavaScript.
- Los textos de interfaz deben ser claros, breves y consistentes en español. Errores técnicos no se muestran crudos al usuario.

## 6. Seguridad y privacidad

- Secretos y claves nunca se guardan en el repositorio ni en el cliente. Usar variables de entorno y mantener `.env`/`instance/` ignorados por Git.
- Hash de contraseñas con algoritmo moderno del stack Flask/Werkzeug; nunca guardar o registrar contraseñas en texto plano.
- Activar claves foráneas SQLite; usar sentencias SQL parametrizadas; limitar operaciones por el ID de usuario autenticado en sesión y validar permisos en servidor.
- Los clientes nativos reutilizan la sesión Flask existente. La cookie de sesión se guarda en el almacenamiento seguro del sistema y se elimina al cerrar sesión.
- Proteger todos los POST con CSRF; usar cookies `HttpOnly`, `SameSite` y `Secure` en producción. No confiar en validación de cliente.
- No confiar en validaciones exclusivamente de cliente. Errores de autenticación y red deben ser comprensibles sin exponer datos internos.
- Usar exclusivamente audio e imágenes propios, de dominio público o con licencia que autorice la reproducción y distribución previstas. Registrar fuente, titular, licencia y atribución exigida para cada recurso.

## 7. Estándares mobile-first y calidad

- Diseñar primero para ancho móvil; evitar desplazamiento horizontal y conservar controles principales alcanzables con una mano.
- El reproductor persistente debe respetar áreas seguras, no cubrir contenido y ajustarse a pantallas pequeñas; en móvil puede expandirse para controles adicionales.
- Estados de carga, vacío, error, falta de red y contenido no disponible deben tener una presentación definida.
- Controles de audio deben anunciar su estado, desactivar acciones imposibles y permitir que el usuario inicie el audio mediante gesto explícito cuando el navegador lo requiera.
- PWA instalable mediante manifiesto y estrategia de caché limitada al shell y recursos públicos aprobados. No se promete descarga ni reproducción offline de canciones en el MVP.
- No iniciar reproducción automática con sonido. Respetar los límites de reproducción en segundo plano impuestos por cada navegador.

## 8. Cambios a estas reglas

Toda excepción o cambio de alcance se registra primero aquí o en la especificación que corresponda. Los cambios de stack o experiencia requieren actualización previa de los Markdown afectados y aprobación explícita antes de continuar.
