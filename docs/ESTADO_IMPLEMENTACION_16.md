# Estado de implementación — iteración 16

Registro de trabajo, 31/10/2026. El plan maestro sigue siendo la referencia de alcance; este documento separa lo implementado de lo que aún debe comprobarse.

## Disponible en el proyecto local

- Ruta principal Defender, apuntado por zona, guardián activo, ataques automáticos y cambio de personaje; HUD de combate compacto y pausa.
- Encuentro piloto de tres minutos, enemigos, jefe, experiencia y elecciones temporales; la pausa permite consultar las mejoras elegidas. Las evoluciones pueden ofrecerse en la siguiente subida de nivel o recompensa de encuentro tras completar su receta, en lugar de esperar obligatoriamente un capítulo. Sus valores son hipótesis de balance, no garantía de diversión ni de paridad con otro juego.
- Inventario persistente, equipo, afinidades y recompensas con recibos para impedir duplicados; migración de perfiles anteriores.
- Gemas, ranuras, fusión, mejora y reforja en la armería. Tras la primera partida se reciben tres gemas de prueba.
- Tres ramas permanentes del árbol con costes visibles; vida, daño básico y recarga se incorporan al estado de combate. La compra se guarda con un recibo idempotente.
- Segundo santuario de otoño que se desbloquea al ganar el primero, con escenario y jefe propios provisionales; colección de piezas descubiertas con premios de luz reclamables una sola vez por hitos.

## Verificaciones realizadas

- Pruebas automatizadas de combate (51, incluidas carga del santuario de otoño, efectos permanentes, invalidación de objetivos y señales distintas de impacto/fallo), equipo en combate (39), HUD y pausa (50), inventario (44), forja (61), flujo/migración (61) y árbol/gemas/santuario/colección (19).
- Se añadió una señal sonora suave y limitada para un fallo con enemigos presentes. Su mezcla y utilidad perceptiva siguen pendientes de escucha y prueba humana.
- Una prueba adicional recorre elecciones por semilla y confirma que una evolución se puede elegir al subir de nivel una vez completada la receta.
- Una simulación reproducible que apunta siempre al enemigo más cercano reveló que el calendario anterior sólo llegaba a 3–4 enemigos simultáneos. Se duplicaron los enemigos comunes salvo en las dos primeras entradas: el caso simulado del claro pasó de 28 a 50 apariciones y de 4 a 7 enemigos simultáneos. El caso sin apuntar pierde cerca de los 52 segundos. Una densidad experimental todavía mayor perdió en el claro y ganó en otoño. Son señales de calibración con una política automática, no una prueba de diversión ni una tasa de victoria humana.
- En la curva elegida, una segunda política que actualiza el apuntado sólo una vez por segundo también supera ambos santuarios con la semilla probada; conserva aproximadamente 76 % de vida en el claro y 86 % en otoño. Esto sugiere que aún hay margen para aumentar tensión y que los santuarios no están equilibrados entre sí, pero no sustituye mediciones con jugadores.
- Una variante exploratoria de un enemigo común adicional por evento subió el claro a 64 apariciones y terminó con 48 % de vida para la política de apuntado de un segundo. Se conserva como hipótesis, no se activa hasta contrastarla en una sesión real: los bots reaccionan, usan poderes y eligen cartas de manera distinta de una persona.
- La primera exploración de roles usó dos guardianes para Vigía y Tejedor y tres para Paladín, por lo que sus resultados no eran comparables. Se repitió con los mismos tres integrantes y una semilla: en el claro quedaron 99 % de vida con Vigía, 77 % con Tejedor y 96 % con Paladín; en otoño, 91 %, 43 % y 16 %, respectivamente. La política apunta al enemigo más cercano al árbol, aunque esté fuera del alcance del héroe; además elige la primera carta y usa poderes de forma automática. Son diagnósticos, no una clasificación de personajes ni tasas de victoria humana.
- En esa prueba los guardianes parten de posiciones distintas: un enemigo cercano al árbol no necesariamente está en alcance del guardián seleccionado. La guardia del Paladín también bloquea cerca de su posición y los jefes entran por frentes distintos en los dos santuarios. Antes de cambiar atributos hay que comparar políticas que busquen amenazas alcanzables y evaluar la lectura de esa defensa durante partidas reales.
- La sonda ahora conserva el mismo equipo de tres y compara también una política que busca enemigos alcanzables. En el claro, Tejedor termina con 88 % frente a 77 % con el apuntado anterior; en otoño, ambos quedan en 43 %. Son dos políticas sintéticas de una semilla con cartas no controladas: aún no aíslan el balance. Datos completos en `evidence/iteracion-16/balance-roles-roster-igual.json`.
- Prueba diagnóstica local de 60 enemigos y 300 pasos: inicialmente, media 3,685 ms y percentil 95 17,379 ms por paso. Se observó que el estado recalculaba objetivos ya disponibles en una caché corta; tras reutilizarla y comprobar que los objetivos muertos se descartan, otra ejecución dio media 1,388 ms y percentil 95 10,192 ms. La consulta aislada del estado pasó de unos 15,986 a 0,359 ms con la caché preparada. Son mediciones puntuales en esta PC, únicamente de simulación sin gráficos, sonido ni navegador; no acreditan rendimiento real en celular ni 60 fps.
- El motor importó los recursos y exportó Web y Windows sin errores informados. En Chrome de escritorio se abrió el refugio local, se entró a Defender y se observó la retícula tras apuntar; también se compraron una mejora del árbol y un hito de colección.
- La prueba en navegador mostró símbolos ausentes en las cartas y la pausa. Se sustituyeron por iconos dibujados y texto compatible; se observó una elección de tres cartas y el botón de pausa corregidos en la exportación web. Las pruebas de HUD y flujo también pasan tras el cambio.
- En esa misma sesión se eligió una carta, se abrió pausa y se confirmó que la mejora y su destinatario aparecen en la lista de build. El tamaño móvil aún no se ha podido comprobar de forma fiable con el navegador disponible.
- La sesión terminó en derrota y mostró luz, pieza y gemas conservadas. A partir de esa observación se rehízo el fondo del resultado con el paisaje del santuario; el flujo automatizado pasa, pero el nuevo fondo aún requiere revisión visual.
- Para el límite de tamaño del alojamiento se preparó una versión local con el motor comprimido y los datos en dos partes. Se comprobó que arranca en Chrome; aún no acredita publicación ni soporte en todos los navegadores.
- Se corrigió la recuperación de un premio pendiente antiguo y las claves de interfaz de forja para identificadores con caracteres especiales.

## Pendiente antes de presentar la entrega como terminada

- Probar una partida completa con victoria y derrota reales, elecciones, balance y rendimiento con hordas; validar flujo en teléfono físico y tamaños previstos. Una prueba automatizada no sustituye una sesión humana.
- Revisar el segundo escenario y jefe en una partida real; medir visibilidad, escalado, input táctil, efectos y audio.
- Validar el recorrido de forja mediante interacción visible, además de pruebas de funciones; revisar claridad de costes y estados de error.
- Verificar el recorrido visible de colección y resultado, y ajustar los elementos heredados que sigan visibles.
- Actualizar exportaciones web y Windows tras el último cambio, validar la versión distribuida, registrar commit y sincronizar documentación en Drive. Ninguna publicación queda acreditada por la exportación local.
- Las capturas de referencia de Carlos inspiran el diseño; el arte propio y el lore final siguen en desarrollo. El contenido publicado del juego de referencia no se considera una especificación completa.

## Corte OpenCode — 31/10/2026

Detalle completo, evidencias y límites en [CORTE_20261031_OPENCODE.md](CORTE_20261031_OPENCODE.md).

- Se corrigió un bloqueo permanente de recompensas: un diario `*.pending_reward.json` dañado se conserva apartado (`.corrupt-*`) en lugar de impedir todos los premios siguientes. Los identificadores de partida se validan con un patrón acotado.
- El aviso de apuntado, la retícula, «GOLPE»/«CURA» y los números de daño conservan un tamaño legible cuando la cámara aleja el campo; las áreas de daño siguen en unidades del mundo. El aviso se coloca dentro de la pantalla.
- La emergencia del árbol se identifica como «ÁRBOL n/2» o «ÁRBOL 45s», con arco de recarga propio, también en horizontal. El HUD superior tiene un degradado de contraste sobre el mapa.
- `--capture` vuelve a completar una partida hasta el resultado: resuelve las cartas pendientes y apunta con una política automática declarada como tal. Se añadió `--capture-hold` para fixtures externos.
- Copia: «LABORATORIO DE COMBATE» → «DEFENSA DEL ÁRBOL»; «incursión» → «defensa» en los textos visibles.
- Verificación de este corte: 355 comprobaciones en 9 suites (incluye la nueva `tests/iteration_16_save_safety.gd`, 29 casos) y capturas de refugio, combate, pausa, carta y resultado en 320×568, 393×844, 844×393 y 1440×900. Una partida automática con semilla 42 ganó el claro en 152,8 s con 51 bajas y 97 % de vida del árbol; no es un playtest.
- Exportaciones locales nuevas con Godot 4.7.2 en `exports/v16-opencode-20261031/{web,windows}` (salida 0) y revisión del paquete web en Chrome: arranque, apuntado, pausa, abandono, compra del árbol y persistencia tras recargar. Sin carta ni resultado en navegador y sin publicación.
- Sigue pendiente: sesión humana, teléfono físico, audio, rendimiento real, ZIP de entrega y balance de otoño. En la simulación, el Paladín controlado pierde con densidad alta en otoño (16 % de vida en la base); no se cambiaron cifras.
