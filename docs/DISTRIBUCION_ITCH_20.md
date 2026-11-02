# Distribución de prueba — itch.io

Actualización posterior: [Alpha21 publicada](PUBLICACION_21_ITCH.md). Este documento conserva el historial de19/20.

**Estado vigente: Alpha20 publicada y cargada desde la URL pública.** Ver [recibo de publicación20](PUBLICACION_20_ITCH.md): fuente revisada, IDs de archivos, respaldo19 y comprobaciones. Las secciones de preparación y bloqueo siguientes conservan el historial anterior; ya se resolvió el bloqueo de navegador con autorización de José.

Fecha: 02/11/2026. José autoriza retomar itch.io para compartir el prototipo; conserva el código privado en GitHub. Esta entrega no exige cambiar de motor ni retirar la demo anterior de Sites.

## Preparación

Se guardó un proyecto de prueba con ID `5286999`, cuenta `jjmilano`, slug `mundo-momoi`. La dirección del borrador es `https://jjmilano.itch.io/mundo-momoi`; su existencia no significa que el juego esté subido, publicado ni probado. No registrar enlaces secretos de borrador ni credenciales.

La verificación inicial de Cloudflare fue completada por José, al igual que la verificación de correo exigida por itch.io antes de subir archivos. El sitio bloqueó la primera subida hasta que la cuenta estuvo verificada. No se intentó eludir esos controles.

`tools/build_itch_packages.py` verifica hashes y tamaños contra el manifiesto del export 19 antes de empaquetar. Produce un ZIP web con `index.html` en raíz y otro de Windows con el ejecutable, controles y licencias. Comprueba CRC del ZIP y límites de tamaño/cantidad de archivos. Excluye los `.import` del editor. No sube archivos ni publica.

Fuente de los primeros paquetes: `054dd1533e31941bf1bf0107a8cd1500761c98a4`, manifiesto `evidence/iteracion-19/integration-20261101/export-manifest.json`. Paquetes en `exports/itch-19-20261102/`; su manifiesto registra SHA-256. La dirección de combate 20 aprobada después requiere nuevos exports, instrucciones y paquetes antes de describirla como disponible.

## Publicación verificada del corte 19

URL: **https://jjmilano.itch.io/mundo-momoi**. Estado leído de vuelta: `PUBLISHED`, opción `unlisted` activada. Cualquier persona con la URL puede abrirla; no se promociona en el catálogo. Sin pagos ni donaciones. No se publicó un devlog ni se enviaron mensajes a terceros.

La respuesta HTTP sin cookies devolvió 200, título del proyecto, referencia al archivo web y descarga Windows, sin mensaje de acceso restringido. Archivos itch: web `20232297`, Windows `20232296`. El ZIP web se marcó para ejecución en navegador y el Windows sólo para Windows; no se marcaron Linux, macOS ni Android.

En navegador se observaron refugio, inicio de Defender, cambio Vigía→Tejedor con E, retícula con aviso fuera de alcance, pausa y reanudación. Las capturas están en `evidence/distribucion-itch-20261102/`. Es un recorrido automatizado parcial, no una partida humana completa ni una validación del teléfono. La captura negra que impedía observar el resultado en la sesión anterior no apareció en este recorrido de itch; no se afirmó que su causa anterior fuera Sites.

El proyecto contiene los paquetes 19 mientras el combate 20 se implementa. La portada provisional es una captura nativa identificada como fixture de carga, no una ilustración de funciones futuras. Se declararon gráficos, texto y código generados con IA. El formulario de compatibilidad móvil quedó sin marcar hasta contar con prueba física.

## Configuración prevista

### Estado posterior: 20 preparado, publicación pendiente

La revisión de coordinación encontró y corrigió un fallo real del tap de retratos: el fixture anterior mezclaba coordenadas globales y locales. Ver `REVISION_20_COORDINACION.md`. Se generaron paquetes nuevos, fuente `a31070c`, en `exports/itch-20-reviewed-20261102/`. No sustituirlos por el export anterior de DeepSeek al actualizar el sitio.

Al retomar la subida, el espacio12 de Ego ya no existía y el inventario quedó vacío. No se creó otro espacio como recuperación, conforme a la skill. La publicación se retoma con José en una nueva sesión explícita. La URL pública sigue sirviendo19. El control20 debe describirse como árbol de foco circular, guardianes automáticos y selección para poderes; no reutilizar las instrucciones de19 que dicen que solo ataca el guardián activo.

- HTML, en desarrollo, gratuito sin pagos; Windows como descarga adicional.
- Lanzamiento al pulsar en pantalla completa, sin autoinicio ni scroll interno del iframe.
- Sin SharedArrayBuffer: el export actual usa un solo hilo.
- Declaración de generación por IA en gráficos, texto y código; no atribuir esos recursos a Carlos.
- No marcar compatibilidad móvil certificada antes de probar un teléfono real. El modo móvil del portal permite intentar el lanzamiento con advertencia.
- Guardado local por navegador/dominio. El nuevo host no importa automáticamente el progreso de Sites. No modificar ni borrar aquel perfil.
- Mantener borrador hasta tener archivo jugable y revisar la página. No anunciar una URL como demo funcional antes de cargarla realmente.

## Fuentes y límites

[Guía oficial HTML5](https://itch.io/docs/creators/html5): ZIP, archivo de entrada, fullscreen, límites y móviles. [Guía de calidad](https://itch.io/docs/creators/quality-guidelines): describir con fidelidad y declarar el uso de IA.

Una subida exitosa no comprueba apuntado, habilidades, pausa, cartas ni guardado. La medición nativa Windows se documenta por separado en `RENDIMIENTO_20.md`; ni esa medición ni una ventana de tamaño vertical validan Android.
