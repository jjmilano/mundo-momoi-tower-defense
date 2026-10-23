# Iteración 14 — ejecución

Estado: en implementación. La demo pública anterior no acredita estos cambios.

## Resultado buscado

Defender con dos o tres guardianes, ganar experiencia compartida, elegir una de tres mejoras y observar cómo cambia la forma de atacar. Conservar puestos con autonomía local, ataques básicos automáticos y poderes manuales con objetivo inteligente.

## Reparto y dependencias

1. **Progresión / Luna:** `run_progression.gd`, catálogo JSON y contrato. RNG propio, eventos idempotentes, colas de elecciones, rangos y recetas. No editar batalla o interfaz principal.
2. **Interfaz / Luna:** `run_hud.gd` y `upgrade_choice_panel.gd`. Retratos seleccionan; botones separados activan poderes. Después integrar en `main.gd` y refugio.
3. **Arte / Luna:** assets por capas, manifest de pivotes y procedencia. Árbol, terreno, recinto rombo, guardianes, enemigos y retratos. Revisión del piloto antes de ampliar.
4. **Integración de combate:** un único propietario de `battle.gd`. Efectos reales de cada carta, XP al morir, pausa de simulación, oleadas secuenciales y enfriamientos por instancia/habilidad.
5. **Orquestación:** revisar contratos, integrar presentación, revisar límites y documentar entrega. No confundir archivos generados con funcionalidad integrada o publicada.

## Progresión

- Nivel inicial 1; máximo 9. Costes incrementales: 12, 20, 30, 42, 56, 72, 90, 110.
- XP: básico 1, corredor 2, bruto 5, chamán 4. Se acredita al morir; partículas son presentación.
- Conservar excedente y encolar niveles múltiples. Elecciones de nivel antes de recompensa de oleada.
- Una elección pausa daño, movimiento, recargas y calendario de entradas. Omitir no cura.
- Mejoras de partida; no modificar estadísticas base ni guardar poderes temporales en el perfil.
- Cartas con objetivo ya identificado, rango y efecto claros. No ofrecer mejoras agotadas o destinatarios ausentes.
- Evoluciones se ofrecen en la recompensa entre oleadas si se reúne la receta; nunca se activan automáticamente.
- Curación de 10% o barrera temporal no acumulable son cartas de respaldo explícitas.
- Reducción de recarga limitada a 35%; intervalo básico mínimo 0,3 s. Proyectiles secundarios sin recursión de procs.

## Combate y escenarios

Se conservan escenarios históricos. Nuevos JSON `iteration_14_quick_2/3` y `iteration_14_long_2/3`:

- Corto: tres oleadas de 60 s de entradas, más limpieza.
- Experimento de Carlos: tres oleadas de 180 s de entradas, más limpieza.
- Dos guardianes: 28/40/52 enemigos por bloque. Tres: 42/60/78.
- Tres bloques por oleada larga; sectores alternados.
- Aproximadamente 70% básicos, 20% corredores y 10% especiales. Oleada 1 usa brutos; posteriores alternan brutos/chamanes.
- Máximo 60 enemigos vivos. Encolar entradas excedentes, nunca descartarlas.
- Siguiente oleada solo tras limpiar y resolver elecciones. La derrota cancela toda elección pendiente.
- No certificar balance por estas cifras: son parámetros iniciales.

## Controles e interfaz

- Seleccionar retrato no lanza una habilidad. Dos botones del guardián seleccionado.
- Q/E cambia guardián; 1/2 poderes; R emergencia; espacio pausa.
- Swipe limitado a retratos. Inspección prolongada no dispara al soltar.
- Sin objetivo válido no gastar recarga.
- Barra superior compacta: árbol, oleada y XP. Arena ocupa la superficie principal.
- Botones táctiles de al menos 48 px; texto funcional de al menos 16 px.
- No reiniciar combate o elegir automáticamente al cambiar dimensiones.

## Arte

Usar el concepto de santuario aprobado: ruinas, bosque, piedra cálida, árbol ámbar, figuras legibles. Ver `ITERACION_14_COMPOSICION_ROMBO.md` para la nueva variante solicitada. El recinto es una capa visual; no introduce reglas de muro sin diseño explícito.

## Cierre

Integración funcional y revisión visual preceden exportaciones. Registrar límites de comprobación, guardar código/documentación, exportar Web/Windows y actualizar la misma URL pública. Actualizar el apéndice del equipo en Drive preservando el texto original de Carlos. No enviar mensajes al equipo.
