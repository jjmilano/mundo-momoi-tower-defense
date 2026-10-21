# Iteración 08 — el escenario vuelve a ser el juego

21/10/2026. José rechazó la composición de 07: mapa pequeño rodeado de formularios, demasiada apariencia de plantilla y poca diferencia perceptible al iniciar la propuesta de Carlos. Esta ronda rehace la presentación y añade una acción directa del jugador.

## Cambios

- **Mapa continuo:** escenario y árbol nuevos, con superficie suficiente para componer y desplazar la cámara. Fondo a toda la superficie disponible del juego; interfaz sobre el mundo. No se estira el mapa para llenar un teléfono ni se reduce una ventana de escritorio en miniatura. La pantalla completa del navegador sigue dependiendo de sus barras y permisos; ocupar el viewport no equivale a ocultar Chrome automáticamente.
- **Refugio:** navegación y ficha sobre el claro, con pergamino cálido, madera y musgo. Panel lateral acotado en escritorio; hoja inferior desplazable en vertical, con Entrenar siempre visible. Se retiran los formularios antiguos y sus funciones de presentación redundantes de `main.gd`.
- **Guardianes:** retratos elegibles con estado del equipo, puestos, función, poderes, talento, prioridad inicial y equipo. Se conservan los tres retratos originales provisionales; no se declara que esta ronda creó tres personajes finales.
- **Armería:** una alternativa visible por vez, ilustración del tipo de arma, variantes Equilibrado/Ligero/Contundente, daño por impacto, intervalo y DPS nominal calculados para ese héroe. Compra y equipado mantienen sus transacciones anteriores; cambiar una ficha no compra automáticamente.
- **Variante explícita:** Árbol sin muros o Anillo aparecen en preparación y en combate. La selección se guarda con la preparación. Por defecto se presenta la propuesta de Carlos, salvo selección guardada. Ambas pueden entrenarse y jugarse como incursión; se retira el bloqueo de recompensas de la variante de 07 para no ofrecer un acceso principal inutilizable. El balance y la recompensa siguen siendo provisionales.
- **Cámara:** arrastrar desplaza la vista con límites; también WASD/flechas. F, Inicio o Centrar recuperan el árbol. La simulación conserva sus coordenadas, alcance y rutas: mirar no mueve héroes ni enemigos. Indicadores señalan amenazas fuera del área visible o tapadas por el HUD. Rotar conserva el mismo combate y desplazamiento de cámara.
- **Pulso del árbol:** toque o clic cerca de un enemigo vivo dispara desde el árbol. Daño base 12, recarga 0,65 s de simulación; la marca existente puede bonificarlo. Busca el blanco más cercano al punto dentro de 65 unidades del mundo. Sin blanco no gasta recarga. Funciona en ambos tableros, no usa luz ni se activa solo. El daño se aplica al llegar el proyectil, no al hacer clic. Resultados: disparos y vida realmente restada, sin contar sobre-daño.
- **Gesto inequívoco:** un desplazamiento de más de 12 unidades de interfaz convierte el gesto en arrastre y cancela el disparo al soltar. Una sola entrada emulada desde el toque evita procesar dos veces. La pérdida de foco cancela un gesto incompleto. Controles de poder y menú no transmiten clics al terreno.

## Criterio y costes

La cámara no es un mundo abierto nuevo. Desplazamiento limitado a ±165 horizontal / ±120 vertical: suficiente para revisar un frente sin perder el árbol lejos del escenario. En móvil algunos frentes quedan fuera del encuadre para dar tamaño útil a personajes; se compensan con avisos y Centrar. La conveniencia de esa composición necesita una prueba física.

El pulso da participación directa, pero suma daño y atención a una defensa antes automatizada. No podemos afirmar que 12/0,65 esté equilibrado ni que pulsar repetidamente sea divertido. Si obliga a hacer clic sin decidir, el siguiente ajuste recomendado es una carga breve o limitar oportunidades útiles, antes de aumentar el daño. No añadir costes persistentes para corregir un problema de atención.

El arte del mapa y árbol es generado para el prototipo con dirección concreta de pixel art y espacio táctico, reemplazable por Carlos. No sustituye dirección artística, diseño final de héroes ni lore. Véase `assets/maps/README.md` para procedencia y prompts. El escenario ilustrado no introduce colisiones en cada roca: las rutas reales permanecen en la simulación.

## Arquitectura

- `scripts/refuge_ui.gd`: presentación del refugio; conserva una instancia durante su vida para sostener callbacks de controles. Las reglas económicas permanecen en `expedition_store.gd`.
- `scripts/equipment_art.gd`: emblemas propios de armas y variantes, sin dependencias.
- `scripts/arena_camera.gd`: transformación de presentación, desplazamiento, conversión inversa del punto al mundo y separación clic/arrastre. No calcula daño.
- `scripts/battle.gd`: valida la petición manual, cooldown y blanco, proyectil y daño real. `tree_attack_at()` rechaza pausa, resultado y falta de objetivo.
- `scripts/battle_view.gd`: terreno y árbol ilustrados, indicadores y efectos. Las reglas de muros siguen dependiendo del modo real del combate.
- `scripts/main.gd`: composición del HUD, navegación y entrega del modo/equipo. Mapa debajo; controles arriba. La selección real se ve en el título de combate.

## Revisión con skills

Se aplicaron Godot GDScript Patterns y Frontend Design con el contexto de `.impeccable.md`. Se consultó la versión vigente de [Web Interface Guidelines](https://raw.githubusercontent.com/vercel-labs/web-interface-guidelines/main/command.md), adaptando los principios aplicables a Godot: foco visible, controles de tamaño útil, alternativa de teclado al arrastre, texto que se ajuste, separación de gestos y preferencia de movimiento reducido. El navegador inicializa esa preferencia desde `prefers-reduced-motion`; también conserva el ajuste manual.

Las reglas HTML/ARIA no se pueden dar por cumplidas por dibujar una interfaz dentro de un canvas. No se certifica accesibilidad con lector de pantalla ni contraste AA completo. OpenAI Docs fue solicitado, pero su propio alcance excluye el desarrollo genérico de juegos: no se usa para justificar reglas de combate o ergonomía.

## Verificación

Capturas y comprobaciones acotadas registradas en `artifacts/capture-v08.log`, con perfiles de captura separados. Se comprobó el recorrido por los callbacks de Guardianes, Armería y Entrenar; el combate iniciado conserva `tree` y cuatro muros en cero. Una entrada sobre enemigo produce un disparo y daño real al impacto; arrastrar no añade un disparo. El cambio de tamaño conserva instancia de batalla y desplazamiento.

Se revisan escritorio 1440×900, vertical 393×844 y horizontal compacto 844×393. Capturas seleccionadas en `docs/media/iteracion-08-*.png`. Son comprobaciones técnicas del entorno local, no un playtest humano ni certificación táctil en iOS/Android. El primer pase de captura encontró una referencia de cámara caducada en el propio script de captura durante un cambio de tamaño; se corrigió su referencia al controlador actual y se repitió el recorrido.

Compilaciones, publicación y sus límites se registran en `docs/DISTRIBUCION.md`. No se presentan las suites antiguas de v2 como evidencia de esta ronda. Pendiente: rendimiento en teléfonos reales, comodidad del gesto frente a los poderes, balance con pulso, aprendizaje y elección entre ambos tableros.

### Cierre publicado

Sites 8 confirmado: `appgdep_6ad8cf1fb2c4819183735e71b4f142d4`, succeeded. Código `0c53875bbdc82a6ea4db03bb857af1b99ad81fc2`. Revisión web: título 08, entrenamiento de árbol sin muros, mapa a todo el viewport, vista vertical emulada y registro consultado sin errores/advertencias. El último recorrido local finaliza sin fugas reportadas. El override del navegador se restablece.
