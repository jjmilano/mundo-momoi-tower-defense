# Iteración 09 — oleadas, apoyos y balance provisional

**21/10/2026 · Publicada como Sites 9; balance provisional.** Esta nota registra el cambio de encuentro y sus límites; no reemplaza el historial de [08](ITERACION_08_CLARO.md).

## Encuentro

La defensa pasa del ritual fijo de dos minutos a tres oleadas. El encuentro reúne 110 enemigos; antes eran 49 en toda la partida:

| Oleada | Enemigos | Entradas | Composición |
| --- | ---: | ---: | --- |
| Leer y responder | 24 | 4 grupos de 6 | 16 Brotes, 8 Corredores |
| Cortar el apoyo | 36 | 6 grupos de 6 | 20 Brotes, 9 Corredores, 5 Demoledores, 2 Chamanes |
| Sostener el ritual | 50 | 5 grupos de 10 | 21 Brotes, 16 Corredores, 10 Demoledores, 3 Chamanes |

El último grupo entra en el segundo 109. Llegar al segundo 120 **no** declara victoria: esta solo ocurre cuando se agotó el calendario de grupos y no quedan enemigos vivos. El reloj acompaña las fases y puede pasar a limpieza final. El núcleo destruido termina la defensa en derrota. Los atributos de los enemigos siguen intactos. Tras el diagnóstico de oleada 3 se bajaron los Demoledores de 15 a 10 y los Chamanes de 5 a 3, conservando 50 cuerpos; se buscó reducir la necesidad de mantener el pulso manual sin eliminar la presión de la última fase.

La vista **Reconocimiento** presenta los segundos, sectores y tipos de enemigo de cada entrada. Las cuatro entradas permanecen activas; la formación prioriza un frente, pero no bloquea los ataques a los otros. Esta lectura adelanta la composición y dirección sin cambiar las reglas del encuentro.

## Acciones y apoyos en evaluación

- **Guardianes móviles:** opción independiente que los hace acercarse a amenazas y volver a su puesto. Se alejan hasta 55 unidades de su posición inicial (95 para Paladín) y avanzan hasta 65 unidades de mundo por segundo. Sus ataques y poderes siguen la lógica automática existente.
- **Brotes defensores:** dos apoyos opcionales al norte y al sur del árbol, disponibles en ambos modos de defensa. Cada uno ataca automáticamente a un enemigo válido de su mitad dentro de un radio de 220 unidades, con 10 de daño y 1,8 s entre disparos. La elección de blanco es aleatoria entre los válidos y usa un generador aleatorio separado. Ambos apoyos tienen su propio interruptor.
- **Pulso manual:** sigue disponible con 12 de daño y 0,65 s de recarga. El clic o toque identifica el área cercana al blanco; el disparo se aplica al impactar. No cambia el objetivo automático de los poderes de los guardianes.

Los interruptores de guardianes móviles y brotes son independientes y no cuestan luz. Son ayudas de prototipo; su presencia no demuestra que la partida esté equilibrada.

### Paladín

**Paladín** conserva el identificador interno sentinel para mantener los perfiles guardados. Su básico es melee: un barrido de hasta tres enemigos dentro de un arco de 90°, con alcance 90 unidades de mundo, daño 32 y cadencia de 1,1 s. **Amparo** y **Savia** conservan su activación instantánea, sin canalización. Una espada y un escudo procedurales acompañan el barrido. Estos son los valores definitivos de esta ronda; la simulación no certifica que el rol esté equilibrado.

## Lectura del balance

El artefacto [balance09.json](evidence/iteracion-09-balance.json) resume nueve simulaciones: tres parejas, en modo Árbol sin muros, con semilla 42, talentos predeterminados, equipo equilibrado y ambas opciones activadas. La política pasiva no activa poderes ni pulso; la de poderes intenta usar las cuatro habilidades cuando están disponibles; la tercera suma un pulso cada vez que recarga, apuntado al enemigo vivo más próximo al árbol. Son reglas automatizadas, no partidas humanas.

| Pareja | Pasivo | Poderes automáticos | Poderes + pulso continuo |
| --- | --- | --- | --- |
| Vigía + Tejedor | Derrota · 98,4 s · 56 bajas | Victoria · 127,9 s · 400/600 de núcleo | Victoria · 122,7 s · 600/600 de núcleo |
| Vigía + Paladín | Derrota · 96,6 s · 51 bajas | Derrota · 132,3 s · 106 bajas | Victoria · 129,2 s · 600/600 de núcleo |
| Tejedor + Paladín | Derrota · 97,0 s · 53 bajas | Derrota · 106,3 s · 75 bajas | Victoria · 129,7 s · 500/600 de núcleo |

Las tres pruebas pasivas terminan antes de recibir los 110 enemigos. Con los poderes activos, solo gana Vigía + Tejedor. Al añadir el pulso en cada recarga, las tres parejas ganan; el daño real de ese pulso fue 1.046, 1.446 y 1.471, respectivamente. El máximo simultáneo observado varió entre 17 y 39 enemigos. En esta política automatizada, las dos parejas con Paladín pierden si no se pulsa manualmente; esos resultados señalan dependencia del pulso en el bot, no prueban que la unidad esté equilibrada o desequilibrada para personas.

Esto **no** certifica balance ni equivale a una tasa de victoria entre personas: son nueve casos, una semilla, una formación de modo y acciones automatizadas. Falta observar cuánto valoran jugadores el timing, si leen las entradas, si los poderes se sienten útiles sin pulsar sin parar y cómo responden los controles físicos. La iteración queda abierta a ese contraste.

## Feedback de Carlos y decisiones pendientes

En el audio de las 15:11, Carlos propone distinguir mejor las oleadas, anticipar tipos y sectores de entrada, y probar apoyos automáticos con dirección fija. El panel de Reconocimiento ya muestra el calendario completo; los dos brotes actuales cubren semiplanos norte y sur, sin apuntado manual. Son propuestas de diseño, no requisitos aprobados.

En el audio de las 15:13, Carlos imagina cambiar de guardián con swipe, elegir el ataque y señalar manualmente su objetivo. El cambio de guardián por swipe ya existe desde la iteración 08. José prioriza conservar el objetivo automático útil en los poderes: la selección manual de blancos para esos poderes queda descartada por ahora. El pulso del árbol sigue siendo una acción manual separada.

El audio de José de las 15:08 consulta progresión, recompensas y equipo: no confirma requisitos de Carlos. Las siguientes preguntas adicionales sintetizan los huecos detectados durante esta iteración y quedan listas para consultar, sin bloquear el trabajo:

1. ¿Preferís que los guardianes se muevan automáticamente hacia las amenazas y vuelvan a su puesto, o que podamos reubicarlos entre oleadas?
2. ¿Los brotes defensores deberían competir por los espacios del equipo o funcionar como apoyo adicional?
3. ¿Tiene sentido dar alguna recompensa si la defensa termina en derrota?
4. ¿Conviene comprar mejoras en el refugio antes de salir o permitir mejoras entre oleadas?
5. ¿El pulso manual del árbol agrega una decisión útil o suma trabajo que distrae del uso de poderes?

La recompensa actual por victoria y las mejoras del refugio siguen en evaluación; estas preguntas todavía no fijan una solución.

## Entrega y comprobaciones

- [Demo pública](https://mundo-momoi-demo.tempestsouthern.chatgpt.site/): Sites 9, despliegue `appgdep_6ad9082a107c81919a3cffd9498ab389`, confirmado `succeeded`. Fuente Sites `2fa17658a11b15939559e1711a3b40a764fb9537`; código `2b91e3c251d3fe17abef1e5158176aa4b8bfff25`.
- Exportaciones Web y Windows release sin errores de script/exportación. Editor omite `docs/` con `.gdignore`: las capturas documentales no forman parte de los assets del juego.
- Comprobación focalizada: Paladín golpea tres blancos dentro de su arco; no golpea detrás ni fuera de alcance; genera barrido, no flecha; su desplazamiento respeta 95 unidades. El reloj no concede victoria con enemigos vivos; limpiar las entradas sí.
- Recorrido nativo a 1440×900, 393×844 y 844×393: selección de guardianes/armería, entrenamiento sin muros, pulso con daño 12, arrastre sin disparar y misma batalla/cámara al cambiar orientación.
- Revisión pública: título 09, selección de Paladín, sustitución de pareja e inicio de entrenamiento vertical. Sin errores/advertencias en el registro web consultado. Override del navegador restablecido. [Captura web vertical](media/iteracion-09-web-vertical.jpg).
- [Captura del refugio](media/iteracion-09-desktop-refugio.png), [combate poblado](media/iteracion-09-mobile-combate.png) y [ficha de Paladín](media/iteracion-09-paladin.png). También se corrigió el indicador de talento seleccionado, que comparaba solo el primer carácter de su identificador.
- GitHub privado actualizado en la rama existente, sin merge. Registro agregado y leído de vuelta en el documento compartido de Drive, conservando el original de Carlos. No se enviaron preguntas externas.
- Estas comprobaciones no sustituyen un playtest humano, tacto físico ni pruebas de rendimiento en dispositivos de gama baja. Sigue pendiente revisar la dependencia del pulso de las parejas con Paladín y valorar si los apoyos aportan decisiones útiles.
