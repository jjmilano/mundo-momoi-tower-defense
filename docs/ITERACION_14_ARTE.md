# Iteración 14 — paquete de arte

Paquete generado para cerrar la brecha visual del combate: fondo de santuario, árbol y recinto por capas, tres guardianes, cuatro enemigos y tres retratos. El registro completo de rutas, prompts resumidos, fuentes, dimensiones, alfa, pivotes y escalas está en [`assets/iteration14/manifest.json`](../assets/iteration14/manifest.json).

## Dirección y referencias

- La escena y los actores usan ilustración pintada estilizada, cámara top-down tres cuartos, bosque y ruinas, piedra envejecida y acentos ámbar.
- La referencia aprobada `docs/images/plan13/concepto-escuadron-v2.png` orientó la paleta y lectura del santuario. El fondo es una ilustración nueva completa, no una maqueta colocada como textura.
- La captura de recinto en rombo compartida por José orientó la forma y perspectiva. No se copiaron sus casillas, dados ni tratamiento verde.
- Cada elemento se entrega independiente. El terreno no incluye árbol ni personajes; el árbol y el perímetro conservan transparencia.
- El generador fue OpenAI ImageGen integrado. Los prompts registrados en el manifest son síntesis fieles del brief, no transcripciones literales de cada llamada. No se usaron imágenes externas como textura.

## Rutas runtime

| Uso | Archivo | Formato y tamaño | Ancla y escala runtime |
| --- | --- | --- | --- |
| Terreno | `assets/iteration14/terrain/santuario-cuatro-accesos.png` | RGB, 1536×1024 | Centro del lienzo a `(450,350)`; 1600×1066,67 unidades con escala uniforme. |
| Árbol | `assets/iteration14/props/arbol-sagrado-ambar.png` | RGBA, 1254×1254 | Centro de raíces abajo; el renderer actual dibuja 174×174, con el borde inferior en `CENTER.y + 25`. |
| Recinto | `assets/iteration14/props/recinto-rombo-cuatro-accesos-v3.png` | RGBA, 1536×1024 | Centro del rombo en `(450,350)`; destino 460×306. Tiene cuatro aperturas amplias y no añade colisión ni vida. |
| Paladín | `assets/iteration14/heroes/paladin-combate.png` | RGBA, 1295×1214 | Pies al centro inferior; altura 67 unidades. Versión aprobada para combate. |
| Vigía | `assets/iteration14/heroes/vigia.png` | RGBA, 1214×1295 | Pies al centro inferior; altura 67 unidades. |
| Tejedor | `assets/iteration14/heroes/tejedor.png` | RGBA, 1145×1374 | Pies al centro inferior; altura 67 unidades. |
| Brote | `assets/iteration14/enemies/sprout.png` | RGBA, 1271×1237 | Pies al centro inferior; altura 43 unidades. |
| Corredor | `assets/iteration14/enemies/runner.png` | RGBA, 1230×1278 | Pies al centro inferior; altura 43 unidades. |
| Demoledor | `assets/iteration14/enemies/brute.png` | RGBA, 1312×1199 | Pies al centro inferior; altura 62 unidades. |
| Chamán | `assets/iteration14/enemies/shaman.png` | RGBA, 1230×1278 | Pies al centro inferior; altura 43 unidades. |
| Retrato Vigía | `assets/iteration14/portraits/archer.png` | RGBA, 1254×1254 | Cuadrado, centro del busto; ID `archer`. |
| Retrato Tejedor | `assets/iteration14/portraits/mage.png` | RGBA, 1254×1254 | Cuadrado, centro del busto; ID `mage`. |
| Retrato Paladín | `assets/iteration14/portraits/sentinel.png` | RGBA, 1254×1254 | Cuadrado, centro del busto; ID `sentinel`. |

Las texturas de actores se normalizan por altura después de recortar el bounding box alfa; el ancho conserva la proporción de cada ilustración. Los retratos son fuentes cuadradas para el marco circular de 46–48 px del HUD. No agregué iconos raster: el contrato de UI ya usa glifos vectoriales de `scripts/skill_icon.gd`.

## Estudios conservados

Los borradores que no deben cargar el runtime quedaron separados en `assets/iteration14/studies/`: `paladin-ficha-inicial.png`, `recinto-rombo-basamento-v1.png` y `recinto-rombo-cuatro-accesos-v2.png`. El manifest explica por qué se reemplazó cada uno. La ruta runtime del recinto es v3.

## Verificaciones realizadas

- Se comprobó que cada ruta runtime exista, y se registraron dimensiones, modo de color y bounding box alfa con Pillow.
- Se eliminó alfa residual de 0–8/255 en los PNG RGBA runtime para que el recorte automático no se extienda por píxeles casi invisibles. El lienzo original se conservó.
- El recinto v3 se compuso sobre un verde de bosque para revisar el borde: conserva cuatro accesos y no presenta halo exterior visible.
- Se leyó `battle_view.gd` y `arena_camera.gd` sin modificarlos ni abrir Godot: el fondo usa escala uniforme desde su ancho; el rombo se dibuja centrado y con relación prácticamente idéntica a la fuente; actores se anclan por pies al centro inferior del recorte alfa; la cámara aplica una escala uniforme. No encontré un error sintáctico evidente en lectura estática.
- No se ejecutó Godot ni se certificó una captura en runtime. La importación visual y lectura del conjunto siguen pendientes de la validación de integración.

## Observaciones para integración

- El rectángulo de dibujo del recinto mide 460×306 (relación 1,503 frente a 1,5 de la fuente), sin estiramiento material. La cámara no rota la composición.
- El modelo actual conserva `WALL_RADIUS = 175`; las aperturas del recinto son visuales y no colisionan. La coincidencia espacial exacta con cada arco de muro debe revisarse en la escena integrada si cambia el modo de defensa.
- En `battle_view.gd`, la capa del recinto se dibuja antes de árbol y actores; por eso las siluetas mantienen prioridad visual. La capa no cambia reglas de combate.
