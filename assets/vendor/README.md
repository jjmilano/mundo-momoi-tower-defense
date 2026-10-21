# Recursos externos

Los paquetes se conservan en sus carpetas originales, con el ZIP descargado y el `License.txt` incluido por el autor. Los atlas `Tilemap/tilemap.png` usan celdas de 16 × 16 px, separadas por 1 px (paso de 17 px). Las coordenadas del catálogo son píxeles del atlas sin empaquetar.

| Paquete | Autor y versión | Fuente oficial | Licencia |
| --- | --- | --- | --- |
| Tiny Town | Kenney, 1.1 (2023) | [Página del paquete](https://kenney.nl/assets/tiny-town) · [ZIP original](https://kenney.nl/media/pages/assets/tiny-town/a415fbeb49-1735736916/kenney_tiny-town.zip) | CC0 1.0; licencia incluida en `kenney_tiny_town/source/License.txt` |
| Tiny Dungeon | Kenney, 1.0 (2022) | [Página del paquete](https://kenney.nl/assets/tiny-dungeon) · [ZIP original](https://kenney.nl/media/pages/assets/tiny-dungeon/f8422efb44-1674742415/kenney_tiny-dungeon.zip) | CC0 1.0; licencia incluida en `kenney_tiny_dungeon/source/License.txt` |

Kenney indica que sus recursos pueden usarse también en proyectos comerciales y que la atribución no es obligatoria. Se conserva este crédito voluntario: **Game assets by Kenney (kenney.nl)**. No usar el logo de Kenney como marca del proyecto.

## Catálogo

`assets/sprite_catalog.json` contiene recortes de 16 × 16 px para suelo y unidades provisionales. Las coordenadas se cuentan desde la esquina superior izquierda; para las cuadrículas del paquete, la celda `(columna, fila)` comienza en `(columna × 17, fila × 17)`. Los nombres de unidades (`archer`, `mage`, `sentinel`, `sprout`, `brute`, `runner`, `shaman`) son asignaciones visuales del prototipo, no nombres oficiales de Kenney.

## Tipografía de títulos

`assets/fonts/PixelifySans[wght].ttf` y `assets/fonts/OFL.txt` proceden de la carpeta oficial `ofl/pixelifysans` de [google/fonts](https://github.com/google/fonts/tree/main/ofl/pixelifysans). La fuente variable se reserva para títulos. Licencia: SIL Open Font License 1.1; mantener el aviso de copyright y la licencia al redistribuir la fuente. El cuerpo de texto continúa con la fuente del sistema del proyecto.
`PixelifySans.ttf` es la copia con nombre estable que carga el juego; conserva la misma licencia OFL que el archivo original.

## Tipografía de interfaz — iteración 06

El cuerpo usa `assets/fonts/atkinson/AtkinsonHyperlegible-Regular.ttf`, incluido en el juego para evitar diferencias de fuente del sistema entre Windows y web. Fuente oficial: [google/fonts, Atkinson Hyperlegible](https://github.com/google/fonts/tree/main/ofl/atkinsonhyperlegible). Licencia SIL Open Font License 1.1 conservada en `assets/fonts/atkinson/OFL.txt`; el aviso acompaña las distribuciones web y Windows. Pixelify Sans sigue reservado para títulos. Esta fuente no define la identidad artística final de Carlos.
