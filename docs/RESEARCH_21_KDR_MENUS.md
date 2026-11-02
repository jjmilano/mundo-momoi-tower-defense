# KDR1.8.0: menús contrastados y aplicación a Momoi

DeepSeek terminó la fase3 en la sesión autorizada. Entregó informe, matriz40 filas y estado complete, preservados en `evidence/research-21-kdr-menus/`. **Complete significa cerrado este encargo estático, no ingeniería inversa completa del juego.** No ejecutó APK ni evaluó Momoi. La sesión reanudada escribió en `C:/Users/jjmil/Documents/King dies rich KDR`, pese al directorio inicial del encargo; se comprobó esa salida y se copió solo documentación a Momoi. No hay binarios, bundles ni assets del referente dentro del proyecto.

## Revisión independiente de Codex

Se confirmó SHA256 del base.apk `871c567f650e09f4c8f0716bd627956796df6888d727056e08826a7ecba3f1ef` y tamaño del bundle1.685.513bytes. Lectura acotada de markup/claves: cinco destinos literales armory/kingdom/bestiary/hoard/fame, accesos contextuales market/forge/crowns, stockSize4, maxFoundItems60, reglas junk, sellItems y getMarketStock presentes. Las interpolaciones de destinos no son pantallas adicionales identificadas; las cadenas por sí solas no prueban una operación dinámica.

El informe distingue varias dudas, pero algunas filas llaman certezaA a cadenas. Interpretarlas como **presencia estática de componentes/etiquetas**, no recorrido ejecutado. No se reproduce un porcentaje de paridad. No se adoptan precios ni probabilidades del referente sin calibrar economía propia.

Corrección a su recomendación9: un árbol de72 nodos no es técnicamente incompatible con centro fijo o ausencia de brotes. Se pospone por coste de diseño, balance y producción, no por una limitación del motor o del concepto. Su recomendación de posponer reforja no aplica literalmente: Momoi ya la implementa, por lo que se conserva y reorganiza.

## Organización que sí conviene trasladar

El hub del referente reúne preparación, personaje, equipo y acceso a servicios. Mercado/Forja son destinos contextuales. La lección es jerarquía y contexto: no sumar una pestaña por cada sistema. Momoi mantiene árbol y varios guardianes; no reduce todo a un único rey ni importa su catálogo.

| Función | Estado Momoi21 | Siguiente paso real |
|---|---|---|
| Preparar/iniciar defensa | Inicio compacto con destino y retratos, Defender fijo | Medir claridad con José/Carlos |
| Stats/habilidades del personaje | Ficha Guardianes existente | Mostrar mejor cómo cambia la build y su rol |
| Inventario/rareza/venta individual | Existente, grid/filtro/orden/inspector | Comparación más visual y clasificar descarte con seguridad |
| Gemas/fusión | Existente; ahora submenú dedicado | Validar estados con bolsa poblada y mezcla de rangos |
| Mejorar/reforjar | Existente; ahora Forja contextual a pieza seleccionada | Preview y confirmación legibles |
| Árbol permanente | Tres mejoras reales, sección propia | Diseñar pocas ramas con hitos cualitativos antes de un árbol masivo |
| Afinidades | Datos y efectos propios existentes | No afirmar equivalencia con siete escuelas3/5 del referente |
| Chatarra agrupada | Pendiente | Propuesta antes de vender, excluir equipado/protegido/efecto especial, retorno de gemas, confirmación y recibo |
| Mercado | Pendiente | Oferta pequeña, coste/refresh explícitos y guardado transaccional; evaluar economía |
| Bestiario | Pendiente | Encuentros reales y contrajuego, contador por enemigo |
| Tesoro/fama/temporadas | Pospuesto | No justifica backend/retención artificial antes de validar combate |
| Ajustes | Sonido, movimiento, ayuda; engranaje fuera del contenido | Música/SFX separados, aim/haptics solo con efecto real y pruebas |

## Dudas abiertas del referente

Refresco de mercado; contenidos/reglas exactas del selector de sala/círculo; orden visual de preview de reforja; desbloqueos de bestiario/tesoro/fama; respec parcial. El vídeo de José y fuentes oficiales aportan contexto, pero no cierran esas reglas por sí solos. Para cerrarlas se necesita recorrido observable del cliente o versión web autorizada, no fingir que el análisis estático lo mostró.

Ver `ITERACION_21_REFUGIO.md` para alcance implementado y backlog priorizado; `REPLICA_21_METODO.md` para skills/fuentes. La siguiente prioridad de gameplay sigue siendo agencia del foco y presión con3 guardianes, sin sustituir pruebas humanas por simulaciones.
