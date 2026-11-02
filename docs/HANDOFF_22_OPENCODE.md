# Mundo Momoi22 — encargo de continuidad a OpenCode / DeepSeek

Fecha: 02/11/2026. Encargo explícito de José: handover detallado para continuar con su cuota de OpenCode. Coordina Codex. Modelo previsto `opencode-go/deepseek-v4.1-flash`. Este documento es una orden de implementación y revisión, no una declaración de trabajo terminado.

## 0. Lo que José realmente quiere y lo que rechazó

José está decepcionado con la apariencia. Dio referencias de King Dies Rich, Fire Emblem, Sea of Stars, Zelda y un boceto de Carlos; no quiere seguir explicando cada pantalla. Dice que las imágenes generadas son hermosas pero la implementación queda mediocre, demasiado simple, verde y con formularios. **La prioridad de esta entrega es cerrar esa distancia visual.** No compensar agregando sistemas, descripciones, pestañas o informes.

La iteración21 reorganizó funciones pero conservó grandes superficies beige y botones genéricos. Funciona y pasó pruebas; eso no equivale a calidad visual aceptada. La captura pública21 no es referencia estética a conservar. Es el ANTES a superar.

Referencia visual exigente: `assets/iteration22/studies/refuge-direction.png`. Abrirla con capacidad real de imagen si existe. Representa composición, materiales, jerarquía y densidad; no autoriza inventar slots, equipo, niveles ni contenido falso para parecerse. La imagen no es una implementación y no prueba aceptación humana. José confirmó que precisamente esta distancia imagen→runtime es el problema.

## 1. Objetivo verificable

Entregar un refugio/Armería realmente nuevo: interfaz carbón, marfil y bronce sobre el mundo natural, equipo visual y personajes protagonistas; preparación sin formularios, servicios contextuales; misma integridad del guardado. Capturas reales comparables a la referencia a393×844 y1440×900, más borde320×568 y paisaje844×393. Entregar código, evidencia y build local identificado. **No publicar automáticamente**: el coordinador revisará la calidad visible antes de reemplazar21.

Orden de prioridad:

1. Fidelidad de composición visual del refugio y armería.
2. Coherencia de Guardianes, Gemas, Forja, Árbol y Códice con el nuevo lenguaje.
3. Input, guardado, economía y operaciones intactas.
4. Integrar únicamente los sistemas22 ya seguros: chatarra y mercado contextual pequeño.
5. Dejar paquetes siguientes de combate como backlog accionable; no convertir esta entrega en reequilibrio a ciegas.

## 2. Estado de partida y propiedad

Repo `C:/Users/jjmil/Documents/ChatGPT/Mundo Momoi`. Rama privada `codex/combate-con-identidad-12`; comprobar Git antes de actuar. Último corte público21, fuente runtime `bc5a154f81d3cf8d4dc8c30b5dee770f91854486`, más commits documentales `7930ea5`, `816be80`. No asumir HEAD actual: puede haber corte22 de coordinación posterior.

**Hay trabajo22 sin commit de Luna y Codex. Conservarlo.** Leer `docs/ESTADO_HANDOFF_22.md` y `evidence/iteracion-22/HANDOFF_STATUS.json` para la transferencia de propiedad. No escribir runtime hasta `writers_released=true`. Si aún hay escritor, puedes leer documentación y preparar diagnóstico, no tocar sus archivos.

Propiedad previa:

- Luna `visual22`: `scripts/refuge_ui.gd`, `scripts/refuge_nav_icon.gd`, eventual `scripts/refuge_chrome22.gd`.
- Luna `economy22`: `scripts/item_inventory.gd`, `scripts/expedition_store.gd`, eventual `scripts/economy22.gd`, `tests/iteration_22_economy.gd`, `docs/ECONOMIA_22.md`.
- Codex: handoff, assets22, revisión, distribución y automatización.

Cuando se transfiera propiedad, puedes modificar esos archivos más pruebas22, helpers propios acotados y documentación22. No reescribir `main.gd`, combate, cámara o HUD de pelea salvo regresión concreta demostrada por esta entrega. No tocar perfiles reales ni configuración global, cuentas, credenciales o proveedores. No instalar motor ni otras dependencias porque falte PATH.

## 3. Fuentes que leer, en orden

1. `AGENTS.md` y `.impeccable.md`; última corrección explícita del usuario tiene prioridad sobre notas históricas.
2. Este handoff y `ESTADO_HANDOFF_22.md`.
3. Imagen `assets/iteration22/studies/refuge-direction.png`.
4. `docs/CIERRE_21_REFUGIO.md`, `docs/ITERACION_21_REFUGIO.md`.
5. `docs/RESEARCH_21_KDR_MENUS.md` y matriz `evidence/research-21-kdr-menus/MENU_FEATURES_21.csv`.
6. `docs/COMBATE_20_DISENO.md`, `docs/REVISION_20_COORDINACION.md` solo para no romper invariantes de combate/input.
7. Código actual y pruebas, no la descripción antigua como sustituto del runtime.

La investigación APK de DeepSeek está completa en alcance estático. **No volver a analizar la APK ni ejecutar/instalar el paquete.** No copiar código, sprites, textos, sonidos o fuentes propietarias de KDR. La investigación es evidencia de patrones, no una licencia ni especificación exacta para Momoi.

Skills útiles ya disponibles: `.agents/skills/godot-gdscript-patterns/SKILL.md`, `C:/Users/jjmil/.agents/skills/frontend-design/SKILL.md`, `distill`, `arrange`, `adapt`. `.impeccable.md` contiene contexto. Replica Recon/Diff se leyeron como método, no se instaló un clonador. No ejecutar scripts descargados ni instalar skills globalmente.

## 4. Contrato visual: no basta con cambiar constantes

### 4.1 Paleta y materiales

- Superficie principal carbón/slate aproximado `#171d22`; elevada `#242b31`; hueco de ranura `#11171b`.
- Texto principal marfil cálido `#f2e8ce`; secundario claro `#b9b4a5`. Contraste legible sobre todas las superficies.
- Borde/foco bronce `#a97a43` / oro viejo `#d9ae61`.
- Acción principal ámbar cálido, texto oscuro legible. **No verde** como botón principal o panel seleccionado.
- Verde queda en el escenario/ropa. Violeta o azul se reservan a rarezas/objetos, con forma/etiqueta además de color.
- No grandes pergaminos amarillos, gradientes violetas, vidrio translúcido genérico, neón o tarjetas blancas de SaaS.
- Ornamentación fina en esquinas/filigranas simples, no 4px de borde en cada control. La estructura debe sostenerse sin adornos.

### 4.2 Escritorio1440×900

- Navegación vertical izquierda~88–96px, cinco destinos con glifo y nombre corto, targets44 mínimo. Selección distinguible; teclado visible.
- Encabezado bajo/compacto, sin duplicar marca+título en múltiples cajas. Saldo y engranaje separados arriba a la derecha.
- Armería ocupa franja izquierda útil desde~110px hasta~550–620px según ancho; NO un panel beige de800px de alto. Integrar encabezado de héroe con retrato grande, nombre/rol y pocas métricas.
- Ranuras reales de equipo visibles antes del inventario. Momoi tiene arma y vínculo; no crear ocho ranuras ficticias para emular la imagen.
- Inventario como mosaico de objetos con ilustraciones, badge de rango/rareza/estado. Los nombres o detalles pueden desplegarse al seleccionar. No botones largos de párrafos.
- Centro/derecha reservados al árbol y guardianes del mundo. No ocultar el árbol tras la ficha ni reducirlo a miniatura.
- Dock inferior compacto: retratos del escuadrón actual, capacidad real y Defender ámbar. No duplicar botón de inicio dentro de cada sección.
- Vista Defensa: dos destinos visuales con bloqueo/selección clara, escuadrón y una salida; no explicación larga de victoria/desbloqueo.

### 4.3 Móvil393×844

- Navegación inferior de cinco iconos con etiquetas cortas. Respetar zona segura; sin scroll horizontal accidental ni targets minúsculos.
- Encabezado compacto con nombre, saldo y ajustes; mundo visible aproximadamente tercio superior en pantallas de edición, más en Defensa.
- Panel inferior oscuro de contenido; footer del escuadrón/Defender por encima de navegación. No apilar título+súbtitulo+contador+explicación antes de la acción.
- Equipo en2 columnas cuando cabe; nombres cortos, imagen protagonista, detalles de selección claros. A320px se admite1 columna sin recortar botones.
- El contenido de inventario puede hacer scroll; el footer y la navegación no. No clippear retratos o el coste de una compra.
- Paisaje844×393 debe reorganizar a rail/hoja lateral o composición de altura reducida. No mantener dock que tape media arena por inercia.
- El cambio de orientación no reinicia partida ni borra selección; no se afirma compatibilidad física por usar viewport vertical.

### 4.4 Texto y estados

- Etiquetas de navegación~11–12 mínimo; contenido12–16, títulos18–26 según jerarquía. No solucionar falta de espacio bajando todo a8px.
- Sin tooltip obligatorio para saber precio, efecto principal, cantidad vendida o pieza equipada. Tooltip es ayuda secundaria, no rescate de información crítica.
- Todos los estados importantes: vacío, seleccionado, equipado, incompatible, bloqueado/requisito, sin fondos, comprando, error de guardado y máximo.
- No confundir deshabilitado con ilegible: conservar contraste de textos y explicar el motivo.

## 5. Assets reales ya producidos

- Concepto: `assets/iteration22/studies/refuge-direction.png` (solo estudio, excluir de export).
- Atlas de objetos: `assets/iteration22/ui/items-atlas.png`, PNG RGBA1448×1086,4 columnas×3 filas, cada celda362×362.
- Índices row-major:0 arco,1 bastón,2 espada,3 escudo,4 vínculo esmeralda,5 vínculo ámbar,6 anillo,7 capa,8 gema violeta,9 gema turquesa,10 lingote,11 martillo.
- Dibujar mediante `AtlasTexture` y `Rect2(col*362,row*362,362,362)`. No editar o recortar el PNG a través de scripts de imagen; no hace falta hacerlo para usar regiones.
- Asociar índice a datos reales: slot arma por héroe/definición, vínculos por afinidad y gemas por familia. Una ilustración puede ser provisional compartida por varias definiciones, pero la ficha debe decir su nombre/efecto real.
- Retratos existentes `assets/iteration14/portraits/{archer,mage,sentinel}.png`. No escalar SVG provisional si hay PNG de personaje ya disponible.
- Mundo/árbol existentes se conservan. No atribuir assets generados a Carlos ni presentarlos como arte final.
- La generación fue con herramienta integrada de ChatGPT. DeepSeek no necesita API de imagen ni credenciales; si faltan assets, registrar pedido concreto al coordinador y usar los ya producidos.

## 6. Integridad y arquitectura

- Separar presentación, catálogo y transacciones; no mover reglas de economía al callback UI.
- Helpers de presentación reutilizables para marco, ranura, icono, rareza y comparación. No construir un motor genérico ni duplicar la misma UI dentro de tres páginas.
- Los nodos visuales añadidos sobre botones deben ignorar mouse/touch para que el padre reciba el clic. Las fichas interactivas siguen teniendo foco y tooltip.
- Todo Node creado debe agregarse a un padre o liberarse al abandonar la rama. La21 tuvo un VBox de gema sin padre: se corrigió; no reintroducir fugas.
- Evitar reconstrucciones completas en cada hover. Mantener selección y scroll de inventario al equipar, vender o cambiar de pestaña.
- Las animaciones se detienen en pausa y respetan movimiento reducido. No animar todo el fondo/panel para aparentar calidad.
- En HUD de combate: tree manual+guardianes auto, Q/E/tap/swipe seleccionan poderes. No cambiar ese contrato para embellecer refugio.

## 7. Corte economía22: integrar después de la presentación

Leer `docs/ECONOMIA_22.md` y su suite al transferir propiedad. Si está parcial, terminar su seguridad antes de exponer botones. Contrato previsto:

```text
preview_junk_sale() -> {accepted, ids, items:[{instance_id,name,sale_value}], proceeds, reason}
sell_junk_items(ids, transaction_id) -> {accepted,duplicate,proceeds,total_light,reason}
market_offers() -> [{offer_id,definition_id,name,price,rank,purchased,affordable,definition}]
purchase_market_offer(offer_id, transaction_id) -> {accepted,duplicate,total_light,reason}
refresh_market(transaction_id) -> {accepted,duplicate,reason}
```

### 7.1 Chatarra

- Clasificación MUYconservadora: duplicados del mismo definition_id con alternativa retenida de rank>= y upgrade>=, affixes iguales. Nunca eliminar todas las copias.
- Excluir equipado, legado, protegido/favorito, con gemas/socket, efectos especiales y rarezas altas. Si un campo no existe, no inventar la capacidad de protección como si ya funcionara.
- El jugador primero pide propuesta, ve cantidad/piezas/retorno y confirma. Nada de venta por un solo clic sin preview.
- Revalidar ownership, elegibilidad y precio al confirmar; si cambió inventario, rechazar o pedir preview nueva, no vender otra lista silenciosamente.
- Venta atómica de inventario+saldo+recibo. Reintento no duplica oro. Mismo tx con IDs diferentes es conflicto. Fallo de commit no vende parcialmente.
- UI: acción contextual en Inventario, no pestaña global adicional. Mostrar claramente que se conserva equipo/raros/gemas.

### 7.2 Mercado

- Cuatro ofertas deterministas de catálogo Momoi, estado persistido, coste con luz, comprable una vez por ciclo.
- Precios propios prudentes, al menos3×venta; no arbitraje de comprar/vender ni números copiados de KDR sin criterio.
- Refresco gratuito solo tras nueva defensa realmente terminada y aceptada por award_run_result; abandono no concede refresco. Un run no habilita rerolls infinitos.
- Compra valida saldo, oferta disponible, recibo y commit conjunto. Doble clic/reintento no duplica objetos ni descuentos.
- UI dentro de Armería como servicio contextual, sin cobro real, moneda premium, reloj ficticio ni afirmaciones de tienda online.
- Si la implementación heredada no permite cerrar seguridad con claridad, dejar mercado sin exponer y marcar exactamente la condición; no simular stock con botones que no compran.

## 8. Paquetes de ejecución con puerta de salida

### A — Inventario del corte

Comprobar Git y escritores liberados. Listar archivos modificados22, helpers/assets y pruebas. Leer docs de agentes. No restaurar ni volver al HEAD para “limpiar”. Registrar versión pública21 y fuente local distinta. Crear STATUS running con fase y ownership.

### B — Fidelidad visual de Armería

Completar rail/dock/hoja móvil, retrato, ranuras e inventario con atlas. Capturar escritorio/móvil desde Main real. Comparar estructura con concepto: dónde se mira primero, proporciones del panel/árbol, densidad, legibilidad, presencia del equipo y color. Si solo cambió paleta, sigue incompleto. Escribir diferencias pendientes concretas, no un número inventado de parecido.

### C — Coherencia del resto del refugio

Defensa, Guardianes, Gemas, Forja, Árbol y Códice comparten nuevo tema y jerarquía. No dejar una página beige heredada detrás de una pestaña oscura. Conservar funciones21, targets y navegación de vuelta. Comparación forja Ahora→Después y coste/saldo visibles. Estados sin gemas/inventario vacíos deben parecer intencionales.

### D — Operaciones y economía

Ejecutar backend22 y corregir fallos reales. Integrar preview/confirmación de chatarra y Mercado solo después de cerrar sus transacciones. Poblar fixtures temporales con variedad real de items/gemas para revisar densidad; no agregar inventario al perfil del usuario.

### E — Input y orientación

Clic y touch reales por viewport, no llamar handlers para fingir input. Navegación, selección, scroll, subnav, confirmación/cancelación, Defender. Bloquear click-through al mundo desde paneles. Revisar320×568,393×844,1440×900,844×393; sin reiniciar al rotar. Dispositivos físicos siguen pendientes.

### F — Regresiones

Aplicar suites de abajo. No repetir todo el repositorio por rutina. Ante fallo, distinguir producto de fixture obsoleto; no borrar aserciones para pasar. Repetir solo lo afectado después de corregir. Revisar logs de fugas/nodos y advertencias nuevas.

### G — Build local y revisión

Con fuente congelada y commit claro, exportar Web/Windows22 a rutas nuevas. Registrar HEAD, dirty y hashes. Boot de exe con perfil temporal. Preparar ZIP22 solo tras añadir etiqueta22 al packager de forma consciente y conservar instrucciones de control20/21. **No subir a itch**. Entregar STATUS review_needed con capturas y lista de diferencias; el coordinador decide publicación después de ver el runtime.

## 9. Herramientas y comandos verificados

Godot NO está en PATH. Ejecutable real:
`C:/Users/jjmil/AppData/Local/CodexTools/Godot/Godot_v4.7.2-stable_win64_console.exe`.

Todo test que instancia Main o export debe iniciar con APPDATA temporal absoluto y `MOMOI_TEST_APPDATA` igual, antes del proceso. Los fixtures pueden rechazar perfiles que no cumplan. No usar perfil real para premios, ventas o compras. Ejecutor propio `tmp/run21.py` existe como ayuda temporal y establece entorno por hijo, timeout100s y log; inspeccionarlo antes de reutilizar. No es una API estable ni requiere añadirse al producto.

Nota Windows: Python de MicrosoftStore virtualiza AppData; puede no ver carpetas que PowerShell sí ve. Usar rutas de workspace para fixtures, PowerShell nativo para procesos/archivos fuera si es necesario. No corregirlo cambiando configuración global o copiando secretos.

Pruebas relevantes:

```text
--headless --script tests/iteration_21_refuge.gd       # último54
--headless --script tests/iteration_17_armory.gd       # último39
--headless --script tests/iteration_16_forge.gd        # último61
--headless --script tests/iteration_22_economy.gd      # revisar corte Luna
--headless --script tests/iteration_20_real_input.gd  # entrada de combate si cambia shell
```

Visual:
`--script tests/iteration_16_visual_fixture.gd -- --hub-only --hub-page=armory --armory-mode=equipment --size=393x844 --tag=22-mobile --output=evidence/iteracion-22/visual`.
Admite `armory-mode=gems|forge`; revisar otras opciones reales antes de inventarlas. Noheadless para RenderingServer.frame_post_draw/capturas. Si timeout, matar solo el proceso propio, preservar log y diagnosticar. No bucles infinitos de capturas.

El fixture21 presupone Defender dentro de cada página. Si cambia jerarquía, mantener la propiedad funcional y actualizar búsqueda por nombre estable; no eliminar garantía de accesibilidad. Agregar pruebas22 de nav y operaciones nuevas que demuestren consecuencias, no tests que solo comparen constantes.

## 10. Criterio de calidad y pruebas humanas

- Un test de código no demuestra belleza, comodidad, diversión ni compatibilidad universal.
- Una imagen generada no demuestra fidelidad implementada.
- Una captura debe venir de Main en el código entregado, sin pegar el mockup como fondo para simular una UI funcional.
- No poner sprites o números falsos para llenar el inventario en producción; usar fixtures con etiqueta y perfil temporal.
- No declarar “más adictivo”, “el mejor”, “igual que KDR” o “fluidez móvil certificada”. Hablar de cambios observables y límites.
- Si tu modelo no puede abrir/ver imágenes, indicar ese límite y pedir revisión visual al coordinador mediante STATUS; no afirmar que inspeccionaste capturas.

## 11. Backlog de combate: documentar, no inflar esta entrega

La20 mantiene problema conocido:3guardianes AFK gana tres semillas con90,8%core;2guardianes muestra diferenciaAFK/foco. Eso no está resuelto por menús22. Próximo experimento debe medir aporte del foco, ventanas de poderes y presión legible con builds2/3; sin subir HP a ciegas ni nerfeartodo.

Campos útiles: targets alcanzados por golpe, listo sin blanco, hueco entre ataques, daño porfuente, primer daño alárbol, picos vivos/cola, uso real de poderes. La nativeperf previa RTX3070 no demuestra web/Android. No repetir ingeniería inversa APK en lugar de medir nuestro juego.

Bestiario, skilltree de ramas cualitativas, presets de build y settings música/SFX/aim/haptics son paquetes posteriores con pruebas propias. Torneos, tesoro pasivo, premium y backend online no están autorizados como expansión automática.

## 12. Seguridad de Git, publicación y documentos

Prohibidos git add . / add -A, reset, clean, restore, stash global y borrar históricos. Stage por rutas explícitas. Conservar untracked previos y perfiles. Commits locales útiles y push solo a rama privada actual tras revisión de pruebas; sin merge, release, publicación ni tocarmain.

Itch público actual21: https://jjmilano.itch.io/mundo-momoi. Web20235929, Windows20235928.20 oculto como respaldo. No abrir credenciales, cambiar pagos, marcar móvil certificado o enviar mensajes/devlogs. Sites15 permanece histórico. La sesión de navegador anterior está terminada; no reclamar espacios user-owned sin nueva autorización del coordinador.

Documentar cambios y límites en `docs/CIERRE_22_OPENCODE.md`; aceptación porpaquete en `docs/ACEPTACION_22.md`; pendientes priorizados con archivo/función/causa/test. El coordinador sincroniza Drive conservando originales deCarlos. No fingir upload ni enlace entregado.

## 13. Estado, avisos y antiestancamiento

Actualizar `evidence/iteracion-22/opencode/STATUS.json` al inicio, al cerrar cada paquete y antes de terminar. Campos: status running|review_needed|complete|blocked, phase, last_progress, files_owned, implemented, tests[{name,exit,log}], captures, exports, open_issues, needs_coordinator. No base64 ni tokens/credenciales.

Final al coordinador: commits, archivos, funcionalidades reales, pruebas/capturas, límites, qué falta para publicar. No enviar Slack/email/WhatsApp.

Si una causa se repite3veces, registrar diagnóstico y avanzar en trabajo independiente. No relanzarte ni abrir sesiones/procesos duplicados. No dar porfinalizado el objetivo porque una fase sea difícil. Cuando quede solo revisión visual/humana o datos que no puedes obtener, entregar review_needed con material concreto y detener escritores.

## 14. Checklist final de honestidad

1. ¿El runtime realmente se parece estructuralmente a la referencia22, o solo cambiócolor?
2. ¿Todos los objetos del inventario corresponden a datos reales, con imagen y estados?
3. ¿Podemos usar teclado/touch sin perderselección o gastarrecursos accidentalmente?
4. ¿Hay pruebas de rollback/replay/sinfondos para operaciones nuevas?
5. ¿Se conservaron saves/historial y el combate20?
6. ¿Las capturas son de la fuente entregada y tienen tamaño/estado identificados?
7. ¿Se distinguen implementación, propuesta, pendiente y aceptación humana?
8. ¿No se publicó una versión mediocre solo porque54checks pasaron?

Si alguna respuesta es no, describir el hueco y cerrarlo o dejar revisión requerida con evidencia. No esconderlo en una conclusión optimista.
