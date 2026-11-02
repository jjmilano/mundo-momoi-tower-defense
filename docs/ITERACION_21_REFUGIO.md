# Iteración21 — preparar una defensa, sin leer un formulario

## Pedido y criterio

José rechaza el panel largo de Árbol y las pestañas textuales. Pide más iconos, menos texto y secciones mejor organizadas como King Dies Rich. Referencias ya examinadas: `RESEARCH_15_KING_DIES_RICH.md` (vídeo propio: equipo agrupado, forja separada y selector de salas) y `RESEARCH_20_KDR_APK.md`. Esta ronda no afirma una inspección nueva del cliente del referente.

La mejora propuesta conserva las funciones de Momoi: separar preparar partida de gastar recursos. El inicio debe mostrar destino, escuadrón y Defender; las mejoras persistentes pasan a una sección propia. Un icono sin nombre puede ser ambiguo: se conservan etiquetas cortas, tooltips y foco por teclado.

## Contrato de implementación

- Navegación con cinco siluetas propias: defensa, guardianes, equipo, colección y crecimiento. Sin emojis ni iconos de poderes reutilizados fuera de contexto.
- Inicio compacto, sin introducción, contador redundante ni párrafos de explicación de santuarios. Opciones de destino muestran selección, bloqueo y avance de forma breve. La condición de desbloqueo debe seguir disponible.
- Escuadrón visible mediante retratos; editar equipo sigue siendo posible desde su sección.
- Defender permanece fuera del scroll, accesible aunque se inspeccionen mejoras o inventario.
- Mejoras permanentes conservan coste, rango, efecto y compra segura; moverlas no debe cambiar los datos, monedas ni transacciones.
- La armería conserva filtros, orden, inspección y operaciones. No sumar mercado, monetización ni siete escuelas solo porque el referente las tenga.
- Fondo y personajes tienen espacio para verse; orientación vertical y horizontal reorganizan contenido sin convertir el campo en una miniatura.

## Aceptación

Verificar composición393×844 y1440×900; inicio sin lista interminable, navegación con iconos distinguibles y etiquetas, Defender visible y sin solapamientos. Recorrer cada sección y volver al inicio. Comprobar compra de una mejora con perfil temporal, coste/rango persistido y rechazo cuando no alcanza la luz. Revisar regresiones de armería y entrada al combate. Capturas y fixtures no equivalen a experiencia humana ni certifican teléfono físico.

## Alcance

No se modifican daño, oleadas, dificultad ni control de combate. La alpha20 pública se conserva hasta cerrar y revisar esta ronda. La publicación21 debe identificar su fuente y mantener respaldo20.

## Ampliación explícita de José durante esta ronda

José describe su partida móvil del referente: armería, stats del rey, afinidades, gemas, mercado, rarezas, venta de chatarra, forja, bestiario, tesoro, reino y ajustes; destaca selección de equipo, figura central animada, foco táctil de área, hordas, conteos y jefe tras un minuto. Es observación de José, no validación nueva del agente ni compromiso de trasladar todas las cifras.

Aplicación inmediata: armería con subnavegación Equipo / Gemas / Forja para separar operaciones ya existentes. Guardianes conserva ficha y habilidades; Árbol reúne progreso permanente. Defensa presenta santuario y escuadrón antes de entrar. Ajustes se abre desde un engranaje fuera de las listas.

El problema anterior no era solo el estilo: funciones distintas estaban apiladas. Ocultarlas detrás de iconos sin reorganizarlas reproduciría el problema. Cada sección debe tener un objetivo y conservar acceso explícito a costes, efectos y consecuencias de ventas.

### Siguiente orden de trabajo

| Paquete | Qué construir o mejorar | Criterio para cerrarlo |
|---|---|---|
| Combate/ritmo | Presión por escuadrón, foco de área, respuesta de impacto, cantidad/variedad de amenazas | Comparar juego activo/AFK con2 y3 guardianes; medir huecos entre golpes y p95 con18/40/60 mobs; partida humana |
| Inventario | Rarezas, equipo visible, comparación inmediata y descarte protegido | Ver valor antes de vender; impedir venta accidental de equipado; operación persistida |
| Chatarra | Clasificación y venta agrupada con vista previa, exclusiones y confirmación | Mostrar cantidad/retorno; excluir favoritos/equipados; recibo idempotente sin doble recompensa |
| Árbol | Visualizar ramas permanentes actuales con requisitos, coste y efecto | Cada nodo enlaza reglas reales, no decoraciones; estado compra/bloqueo/máximo legible |
| Afinidades | Mostrar las que de verdad aportan al equipo actual antes de sumar escuelas | Un cambio de pieza permite explicar qué efecto gana/pierde el héroe; no importar los siete sets del referente por cantidad |
| Mercado | Evaluar tienda pequeña de ofertas deterministas con luz y refresco explícito | Economía simulada, precios y fuentes/sumideros claros; sin cobros ni recursos ficticios |
| Códice/bestiario | Registrar enemigos encontrados y contrajuego, no una lista de spoilers | Datos del enemigo real y desbloqueo por encuentro; lectura útil para la siguiente partida |
| Tesoro/fama | Posponer economía pasiva, rankings y temporadas | Solo después de retención/combate demostrados y decisión sobre perfiles/servidor |
| Ajustes | Separar música/SFX cuando haya buses reales, sensibilidad/tamaño del foco si mejora input; vibración solo donde exista soporte | Estado persistido y efecto audible/observable; no switches que no hacen nada |

El modo de minuto+jefe se puede ensayar como escenario separado con datos propios; no sustituir el ritmo actual solo por la descripción del referente sin comparar presión y duración real.
