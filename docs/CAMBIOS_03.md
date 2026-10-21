# Cambios — iteración 03

## Implementado

- Laboratorio abierto: dos guardianes distintos de tres, dos habilidades por guardián y un talento de dos alternativas.
- Cuatro poderes visibles y atajos 1–4; selección cardinal por clic/flechas, pausa y velocidad conservadas.
- Un anillo dividido en cuatro segmentos. Daño, brechas, reparación y protección responden al sector.
- Ritual de 180 segundos, tres fases continuas de 60 segundos y victoria al resistir con el cristal vivo.
- Demoledor con preparación de golpe interrumpible y Chamán con canalización visible de curación.
- Proyectiles normales resuelven daño al llegar usando ID estable de objetivo.
- Los poderes de sector resuelven al activarse y muestran impacto inmediato sobre sus blancos, sin simular un proyectil tardío.
- Paso de simulación fijo a 60 Hz, con acumulación acotada de tiempo por fotograma.
- Alcances iniciales Vigía 270, Tejedor 250, Custodio 260. La formación altera cobertura y prioridad; estos valores necesitan evaluación jugable.
- Aviso del siguiente tipo de enemigo, sector y tiempo de aparición.
- Resultado: daño real por frente/cristal, daño evitado con Amparo, vida restaurada y usos por habilidad. Son medidas descriptivas, no puntuación de diversión.
- Semilla 42 para comparar configuraciones. Selección y último resultado locales en archivos de laboratorio separados del progreso v2.
- Eliminados de la experiencia de laboratorio el presupuesto, reclutamiento, tienda, recarga pagada, premios y bendiciones entre oleadas.
- Investigación y criterios guardados en Git y en un documento nuevo de Drive; se preserva el Doc original de Carlos.

## Comprobaciones técnicas realizadas

- Importación/compilación del proyecto en Godot 4.7.2: salida 0.
- Parseo de scripts modificados y arranque headless realizados durante integración: salida 0, sin errores de script.
- Exportación release Web y Windows: salida 0. Registros locales `artifacts/build-v03-web.log` y `artifacts/build-v03-windows.log`.
- Revisión estática de contratos entre UI, datos, simulación y renderer; `git diff --check` sin errores de espacios.
- Lectura posterior de Google Docs: contenido y secciones presentes, documento dentro de la carpeta del estudio.

No se ejecutó la suite antigua, no se agregaron pruebas nuevas ni se realizó una partida humana completa en esta entrega. Las 110 comprobaciones de v2 pertenecen al historial y no validan las reglas nuevas. Tampoco se verificó visualmente esta interfaz ni se certificó compatibilidad móvil.

## Próxima evaluación

Ejecutar el protocolo de [diseño y balance](ITERACION_03_COMBATE.md) con jugadores. Priorizar lectura de ataques, valor de reservar poderes y viabilidad de las tres parejas. Corregir estas interacciones antes de agregar loot, jefes, campaña o progresión.

## Resumen preparado para el equipo

«Nueva iteración: ritual de tres minutos, dos guardianes con cuatro poderes y talentos, murallas por sector y enemigos con ataques anunciados. Probemos si guardar y combinar poderes cambia la pelea y si se entiende por qué cae un frente. Hay documentación con fuentes y valores editables; el balance sigue en evaluación.»

Este texto queda preparado; no se envió automáticamente a Discord ni WhatsApp.
