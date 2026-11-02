# King Dies Rich — evidencia de control y fluidez

Fecha: 02/11/2026. Complementa `RESEARCH_15_KING_DIES_RICH.md`, sin convertir el referente en especificación exacta de Momoi.

## Evidencia del video aportado

Fuente local original: `C:/Users/jjmil/Downloads/WhatsApp Video 2026-10-30 at 10.18.27 AM.mp4`, duración observada por ffprobe **108,584833 s**. Codex extrajo y revisó seis frames (12, 30, 48, 66, 84 y 102 segundos), guardados como evidencia de investigación en `evidence/research-kdr-20261102/`. No se escuchó audio ni se declara una partida jugada.

- En los frames 12 y 48 se ve un círculo de foco de tamaño considerable separado del trono. El centro cambia de ubicación entre momentos. El protagonista permanece en el centro del escenario.
- En el frame 66 se ve un efecto de fuego dentro de esa zona de foco. Esto prueba una correspondencia visible en ese momento, no la fórmula de adquisición de blancos ni el radio interno.
- Un arquero espectral aparece por encima del rey durante los momentos de combate. No se deduce de esas imágenes su cadencia, prioridad ni dependencia de la selección del jugador.
- La vida del protagonista aparece debajo del combate y los controles visibles ocupan poco espacio. Las pantallas posteriores separan la preparación de equipo y el progreso permanente del campo de batalla.
- El contador de calaveras cambia a lo largo del clip; no se lo usa como cantidad de enemigos simultáneos. No atribuir 91 entidades vivas al frame 66 por ese contador.

El básico lineal y puntual del árbol del experimento 20 de Momoi es una elección de diseño propia. No afirmar que replica por completo el círculo de KDR. La siguiente hipótesis útil es comparar ese apuntado puntual contra un círculo de prioridad/área, manteniendo daño, cadencia y presupuesto de amenazas para aislar qué cambia en legibilidad, corrección de amenazas y accesibilidad táctil.

## Investigación documental delegada

DeepSeek (`opencode-go/deepseek-v4.1-flash`) completó la fase documental en una carpeta aislada. Consultó la ficha de Play, Steam y el sitio oficial; dejó límites explícitos de no haber ejecutado el juego ni analizado un APK en esa fase. Se rechazó como prueba del motor la inferencia basada solo en HTML Next.js: un sitio de presentación no demuestra el stack del juego que carga.

El primer lanzamiento al servidor compartido falló con `Location not found`; el siguiente usó un servidor standalone y completó el encargo. La sesión de investigación es `ses_e633246b5ffeUB3HjMjLLNU7f5`, distinta de la sesión antigua de implementación detenida. No modifica el repo ni perfiles de Momoi.

Fuentes iniciales: [Play](https://play.google.com/store/apps/details?id=com.outlane.kingdiesrich), [Steam](https://store.steampowered.com/app/5377410/King_Dies_Rich/), [sitio oficial](https://kingdiesrich.com/). Las afirmaciones del sitio sobre contenido o cantidades requieren contraste de versión; no prueban rendimiento ni diversión.

## Artefacto Android aportado después

José aportó `King+Dies+Rich_1.8.0_APKPure.xapk`, 31.783.299 bytes, SHA-256 `5dc80228f42545b5752ceffeb50fe0705ba96f76018f81be6cbdff8b32cccb6b`. El `manifest.json` externo declara paquete `com.outlane.kingdiesrich`, versión `1.8.0`, código `22`, un APK base y splits arm64, en y mdpi. Esa declaración externa aún no sustituye comprobar el manifiesto y la firma de los APK internos.

Se encargó a DeepSeek una segunda fase de análisis estático del artefacto concreto: stack, loop, apuntado, cadencias, ataques, director, colisiones/separación, mejoras y persistencia. Los paquetes y recursos permanecen fuera de Git y no se instalan ni ejecutan. El informe estático debe citar archivos/funciones/claves de esta versión y separar conclusiones de hipótesis. No se redistribuye código o arte del referente.

**Fase terminada:** `RESEARCH_20_KDR_APK.md` contiene el informe revisado. Codex comprobó independientemente el hash del APK base, identidad del bundle, bibliotecas en todos los splits y la regla del método de golpe: filtra blancos por círculo, retorna sin objetivos y recorre los candidatos del área. Esa evidencia motivó sustituir el básico puntual de Momoi 20 por un foco circular. Las cifras concretas de Momoi son propias, no se trasladan los valores de KDR como equilibrio aprobado.

La build web oficial cargó su HTML y mostró un menú inicial, pero la ventana de Ego estaba minimizada al intentar capturar; no se consiguió la observación de partida. Los fallos de captura no se usan para juzgar la fluidez del juego ni se declaran resueltos con una suposición.

## Aplicación a Momoi y límites

Prioridad de esta entrega: entrada continua sin cortar ataques al seleccionar; básicos guardianes simultáneos; árbol protagonista; héroes visibles, con personalidad y sin añadir HP propio; eliminar pequeños brotes; dificultad apoyada en presión de horda. La metaprogresión no compensa un combate que se gana sin intervención.

La medición Windows y el probe AFK están separados en `RENDIMIENTO_20.md` y `PRESION_20.md`. Una simulación puede detectar una defensa automática demasiado segura, pero no prueba diversión, comodidad, deseo de repetir ni parecido perceptual con KDR.
