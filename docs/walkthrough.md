# Desarrollo de Ritmo según la guía

## 0. Herramientas

Se preparó Flutter en `.tools/flutter` y se instalaron las dependencias Dart del cliente. Python y Flask se ejecutan desde `.venv`. Flutter genera los proyectos Android, iOS y Windows.

## 1. Contexto

Se mantuvo Ritmo como aplicación musical. FINANPER se tomó como ejemplo del proceso de la guía. Las funciones y la identidad visual proceden de la especificación de Ritmo.

## 2. Especificación y plan

La constitución, la especificación, el plan y las tareas están en los Markdown de la raíz. La web existente y las apps comparten Flask y SQLite.

## 3. Diseño

El cliente incluye tema oscuro, acento esmeralda, ilustraciones de carátulas propias, navegación lateral en escritorio, navegación inferior en móvil y reproductor persistente.

## 4. Desarrollo incremental

Se añadieron las rutas JSON, el cliente Flutter, la biblioteca, el perfil y los controles de reproducción. Las instrucciones de ejecución están en el README de la raíz.

## 5. Datos

La persistencia sigue en SQLite. Se reutilizan las cuentas y el catálogo de la web. No se creó infraestructura Firebase porque el proyecto ya utiliza Flask y SQLite.

## 6. Compilación y publicación

La generación de proyectos nativos terminó correctamente. La compilación Windows se detuvo por falta de Visual Studio con herramientas C++ y Android por falta del SDK Android. iOS requiere macOS y Xcode. No se publicó ningún servicio o aplicación en tiendas.

## 7. Validación

La prueba funcional Python verifica el recorrido de biblioteca con una base temporal. El análisis Dart terminó sin errores y muestra avisos informativos sobre la importación Material en el SDK instalado. Las pruebas Flutter cubren modelos y el control de progreso. La reproducción real queda pendiente de verificación en dispositivos de destino.
