# Iteración 07 — del laboratorio al refugio

21 de octubre de 2026. Comparación de las respuestas de Carlos, decisiones posteriores de José y código de la iteración 06. Las cifras nuevas son hipótesis de prototipo.

## Comparación y decisiones

| Intención de Carlos | Antes de esta ronda | Acción / estado actual |
| --- | --- | --- |
| Divertirse en la pelea y en el timing; probar builds | Autoataques, cuatro poderes, tres parejas y talentos; no diversión validada | Se conserva el núcleo. Armería añade cadencia frente a daño por golpe; entrenamiento abierto para comparar sin grind. Sigue pendiente playtest humano. |
| Posiciones fijas, después opciones por personaje | Frente inicial N/E/S/O con prioridad, alcance real | Ya presente. No añadimos movimiento en tiempo real: competiría con cuatro poderes antes de validar la lectura. |
| Elegir sectores y activar poderes | El objetivo automático fue confirmado después por José | Se mantiene la decisión posterior. El jugador decide cuándo; no se restauran botones cardinales de apuntado. |
| Árbol central y ataques desde todos lados; familias con hábitos | Árbol central, cuatro entradas, grupos programados | Está la geometría y el reconocimiento previo de encuentros. Costumbres por familia y contraposicionamiento siguen pendientes; no se presenta una secuencia de oleadas como IA de facciones. |
| Luz finita para compras, reclutamiento y recargas | Economía desactivada en el laboratorio | Nueva incursión: 30 luz inicial, victoria +15, equipo alternativo 20. Derrota no descuenta; entrar no cuesta. Entrenamiento sin saldo/recompensas y todo el equipo disponible. Reclutamiento, aceleración de recargas y reclamo diario NO implementados. |
| Hub para árbol, equipo, tienda y reclutamiento; identidad | Pantalla de preparación | Nuevas secciones Mi árbol / Guardianes / Armería, vista del claro con la pareja actual y saldo. Identidad visual propia del árbol, personalización y reclutamiento siguen pendientes. |
| Boceto con personaje abajo, dos poderes, carrusel | Retrato inferior, dos poderes principales, dos del compañero, flechas/Q/E/swipe | Se conserva. El boceto orienta composición; no se usa como fondo plano ni se convierte automáticamente en arte final. |
| Sugerencia posterior: quizá quitar los muros y dejar árbol con barra de vida | Cuatro segmentos de muralla y cristal | Variante opcional de entrenamiento «Prueba de Carlos · solo árbol». Conserva la defensa actual para comparar. Una vida de 600 provisional, sin recompensa económica. No es una decisión comercial final. |

La duración 3–5 minutos y tres anillos eran parte de una pregunta/propuesta inicial. Los 120 segundos y un anillo de cuatro sectores son decisiones de experimento documentadas, no requisitos de Carlos olvidados.

## Crítica de diseño

**Recomendación:** mantener el timing como centro y usar la armería para cambiar respuestas, no para exigir farmear daño. Un arma puramente superior haría que el resultado midiera inversión más que decisiones. Las tres alternativas tienen el mismo DPS nominal, aunque el daño desperdiciado al rematar, los umbrales de impactos y el tiempo sin blanco cambian el rendimiento real.

**Luz:** una moneda persistente que también compra recargas puede incentivar guardarlas por miedo a gastar, o convertir una mala defensa en una compra de victoria. Primero probamos adquirir alternativas fuera de la pelea. Acelerar recargas necesita un experimento separado, con feedback claro del coste y comparación contra una reserva táctica por partida. Esa reserva sería una propuesta diferente a la luz persistente de Carlos y no se declarará cumplimiento de su idea.

**Sin muros:** simplifica la lectura de la salud y centra la amenaza en el árbol. También pierde la decisión de reparar una zona, cambia los tiempos de llegada y concentra enemigos bajo la copa. No basta ocultar la muralla: la variante cambia colisiones/radio de objetivo, salud y talento del Custodio. Se conserva Amparo por dirección de impacto; Savia repara el árbol y su talento aumenta la cura cuando queda menos de la mitad. La vida 600 no prueba dificultad equivalente a 4×180 +240: aumenta también la distancia que los enemigos deben recorrer.

**Identidad:** el refugio muestra la pareja real y el claro; todavía no expresa árboles distintos entre jugadores. Hace falta elegir con Carlos qué rasgo del árbol merece personalización antes de añadir cosméticos por cantidad.

**Anuncios y entradas diarias:** no implementarlos en esta ronda. No sabemos aún si el combate invita a repetir. Retención comercial y diversión son preguntas distintas; monetización requiere una decisión posterior del equipo.

## Plan desglosado

1. **Esta entrega:** refugio navegable; armería; luz experimental persistente; entrenamiento gratuito; reconocimiento de oleadas; variante sin muros. Preservar controles y presentación móvil de 06.
2. **Comparación humana:** misma pareja, talento y equipo equilibrado en ambos tableros. Observar si se entiende por qué se pierde vida, si reservar poderes cambia algo y qué defensa apetece repetir. No comparar tiempo de supervivencia bruto como si las variantes estuvieran equilibradas.
3. **Después de elegir tablero:** ajustar ventanas de llegada, protección/curación y avisos; si no hay decisiones claras, corregir eso antes de aumentar contenido.
4. **Familias de enemigos:** una costumbre legible y una forma de contrarrestarla sin exigir un héroe específico. Evitar «orcos siempre norte» como solución que se memoriza sin variación; mostrar reconocimiento y permitir una excepción anunciada.
5. **Progresión:** reclutamiento y una decisión propia del árbol. Mantener comparación gratuita de builds. Después valorar mapas, jefe, loot y economía comercial; no convertir cada uno en requisito de esta ronda.

## Armería y arquitectura

- `data/equipment.json`: equilibrado 1/1; ligero daño×0,8 e intervalo×0,8; contundente daño×1,4 e intervalo×1,4. Solo ataques normales, no poderes, control, alcance ni curación.
- Compra de ligero o contundente: 20 luz; desbloquea esa alternativa para los tres guardianes. Cada héroe lleva una sola. Comprar no la equipa automáticamente; el botón indica la elección por héroe.
- Sin inventario de drops ni rarezas todavía. Compartir el desbloqueo evita exigir tres compras repetidas del mismo concepto durante la prueba.
- `scripts/expedition_store.gd`: perfil separado `user://expedition_profile.json`, esquema validado, guardado temporal/respaldo, deduplicación de recompensa por ID. Errores de lectura sin respaldo válido bloquean escrituras y conservan archivos. Perfil anterior y selección del laboratorio se mantienen aparte.
- `scripts/battle.gd`: recibe equipo resuelto por héroe y modo de defensa. Las definiciones originales no se modifican. Resultado registra equipo/modo para comparar.
- `scripts/main.gd`: navegación, preparación, compra/equipado, modo y recompensa. Rotar preserva el mismo combate como en 06.
- Guardado local: no hay cuentas, sincronización entre PC/teléfono ni saldo autoritativo de servidor. Borrar datos del sitio elimina progreso. No introducir dinero real sobre este guardado de prototipo.

## Nueva devolución del 21/10

La captura de WhatsApp de las 10:56 propone «quizás» quitar los muros. A las 10:57 Carlos pide usar el mismo boceto como referencia preliminar, dice que le gusta el personaje con más detalle y señala FF Tactics como inspiración. No se copian personajes ni assets de esa franquicia.

Se procesaron localmente los audios 10:55:17 (8,69 s) y 10:58:51 (28,99 s) con el modelo ASR ya instalado, sin enviar audio a servicios externos. El primero contiene una palabra mal transcrita compatible con «vertical» por imagen/contexto: se registra como interpretación, no cita literal. El segundo respalda sacar versiones preliminares para detectar ajustes al ver el producto; varias palabras de la transcripción son inciertas. No se extraen reglas de combate nuevas de esos fragmentos dudosos.

## Evidencia y límites

Web y Windows release compilados con salida 0; registros sin errores de script/exportación. Capturas nativas de refugio y armería a 393×844 y combate sin muros revisadas; copia en docs/media/iteracion-07-*.png. No se ejecutó una suite de pruebas ni una partida humana completa. Publicación registrada al cerrar en `docs/DISTRIBUCION.md`. Capturas de interfaz no demuestran diversión ni balance. Siguen pendientes prueba humana, tacto en teléfono real, economía con personas y comparación de tableros. No se ejecutan las suites históricas desactualizadas como certificación de esta versión.
