# Dirección 15 — defensa activa del árbol

Decisión del usuario, 30/10/2026: adoptar el núcleo de King Dies Rich y adaptarlo a Mundo Momoi. Revisadas seis capturas de WhatsApp y grabación local de 108,58 segundos. Se conservan los documentos históricos como registro; este documento define la dirección nueva.

## Experiencia buscada

Árbol inmóvil en el centro de una arena compacta. Hordas desde sus bordes. El jugador dirige la zona de ataque y cambia de guardián según la amenaza. Cadencia automática: la decisión es dónde atacar y con qué personaje. Habilidades y emergencia complementan el disparo. Las bajas, el botín y la elección de mejoras permiten construir combinaciones.

## Interpretación de los comentarios del equipo

- Carlos: árbol en lugar del rey, varios personajes vinculados al árbol, selección durante el combate mediante swipe. Implementación: puestos visuales fijos y un guardián bajo control a la vez.
- Julio: apuntar añade participación. Implementación: toque/arrastre establece objetivo sin exigir pulsar por cada proyectil.
- José: experiencia compacta, sin esquivar caminando por mapas enormes. Implementación: cámara fija en combate activo; amenazas visibles alrededor del centro.
- Carlos: interfaz dibujada y propia. Mantener bosque, ruinas y árbol ámbar; el círculo de piedras otoñal aporta composición y paleta como referencia. No copiar capturas como fondo jugable.
- Mejora frente al referente propuesta: cambiar de héroe altera patrón y función del ataque, con foco visible, sin perder tiempo de combate navegando menús.

## Primera entrega ejecutable

1. Ruta de combate activo aislada por configuración; las partidas anteriores conservan su historial.
2. Entrada de apuntado en coordenadas del mundo; toque/arrastre y ratón; cámara fija; anular entrada al perder foco, pausar o elegir carta.
3. Guardianes fijos; sólo el seleccionado efectúa básicos manuales con cadencia automática. Vigía dispara proyectiles; Tejedor concentra área; Paladín responde a enemigos cercanos. Colisiones y fallos reales, sin impactos garantizados por selección automática.
4. Cambio de héroe por retrato, swipe y Q/E; dos habilidades y emergencia conservadas.
5. Reutilizar XP, elecciones, evoluciones y botín temporal de 14. Escenario inicial menos exigente que el pensado para tres atacantes simultáneos.
6. Revisar parseo, daño dirigido, pausa, cambio de héroe y exportaciones; publicar la variante una vez integrada.

## Producción posterior, con dependencias

El inventario completo está en RESEARCH_15_KING_DIES_RICH.md. La armería actual aún no equivale al sistema de loot del referente.

- Segundo corte: drops de equipo con identidad, comparación antes/después, slots por héroe y guardado; primero pocos efectos que cambien ataques, luego rarezas. Datos versionados y migración sin borrar partidas.
- Tercer corte: escuelas y sinergias por piezas; empezar con tres familias propias y umbrales legibles. No copiar siete escuelas antes de poder equilibrar tres. Evoluciones deben cambiar comportamiento, no sólo porcentajes.
- Cuarto corte: selección de santuarios con modificador, enemigos y recompensa visibles; encuentros y jefes específicos. Reutilizar escenario con variación mecánica, no producir mapas por cantidad.
- Quinto corte: progresión permanente del árbol, gemas y mejoras del equipo. Diseñar sumideros y recompensas juntos; registrar qué se conserva al perder. Reforja requiere vista previa de coste y resultado, sin decisiones irreversibles ambiguas.
- Sexto corte: colección, logros y otras metas. Sólo después de validar combate y economía. No inferir recompensas diarias o anuncios de las capturas.

## Criterio crítico

Un selector de héroes no aporta profundidad si todos resuelven lo mismo. Medir si cambiar de personaje salva situaciones distintas. El Paladín corre el riesgo de ser inútil mientras todo llega desde lejos: su función debe tener una ventana clara cerca del árbol. Apuntar no debe tapar al enemigo con el dedo ni competir con el swipe. Las mejoras permanentes no deben ocultar un combate aburrido o una dificultad injusta.
