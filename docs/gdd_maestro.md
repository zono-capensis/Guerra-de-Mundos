# Documento de Diseño de Juego (GDD) - RTS Histórico Clásico 3D

## 1. Visión General
- **Género:** Estrategia en Tiempo Real (RTS) de construcción de imperios (partidas de 45 min a 2 horas).
- **Estilo Visual:** 3D Low Poly estilizado con cámara elevada estilo *Age of Mythology*.
- **Plataformas:** Desarrollo y pruebas en PC (Linux / Windows), con diseño táctil nativo para exportación posterior a Android y multijugador local (LAN).
- **Modos:** Fase inicial 100% Jugador vs. IA; Fase final Jugador vs. Jugador en red local (Wi-Fi/Hotspot).

## 2. Mecánicas Centrales (Inspiración Age of Mythology Histórica)
- **Los 4 Recursos:** Comida, Madera, Oro y **Prestigio** (generado mediante Monumentos/Templos, estrategias o hazañas según la civilización).
- **Civilizaciones Asimétricas (Base inicial: Griegos):**
  1. *Griegos (Primera en implementarse):* Economía clásica con aldeanos, héroes históricos, tropas de élite resistentes y generación de Prestigio asignando ciudadanos en Templos/Monumentos.
  2. *Egipcios (Fase 5):* Edificios económicos baratos, Monumentos que generan Prestigio pasivo y estrategas/sacerdotes de apoyo.
  3. *Nórdicos (Fase 5):* Infantería que construye edificios militares, carros de bueyes móviles como almacén y Prestigio ganado en combate.
- **Avance de Edades y Patrocinadores:** Al subir de edad (*Arcaica -> Clásica -> Heroica -> Imperial*), el jugador elige entre 2 Líderes/Patrocinadores históricos (ej. Pericles vs. Arquímedes) que otorgan bonificaciones pasivas, unidades/tecnologías únicas y un **Decreto Táctico** (poder de un solo uso sobre el mapa).

## 3. Alcance Estricto de la Fase 1 (El Mundo y el Movimiento)
No implementar combate, edificios complejos ni recursos todavía. La Fase 1 termina cuando se cumplan estos 3 hitos jugables:
1. **Escena Base y Cámara RTS:** Terreno 3D plano con iluminación direccional y cámara orbital/elevada que permite desplazarse (arrastrando o bordes/WASD) y hacer zoom (pellizco o rueda del ratón).
2. **Unidad Base y Navegación 3D:** Una escena de unidad (`Aldeano`) con un modelo Low Poly (o cápsula provisional limpia), `NavigationAgent3D` y `ComponenteSeleccionable` (muestra un aro verde en el suelo al seleccionarse).
3. **Selección y Bus de Órdenes:** Capacidad de seleccionar una unidad con un toque/clic o múltiples unidades arrastrando un rectángulo en pantalla, y enviarles una `OrdenMover` al tocar un punto del terreno 3D.

## 4. Roadmap de Fases del Proyecto
- **Fase 1 (Completada):** El Mundo, Cámara RTS Diagonal, Navegación 3D, Selección y Bus de Órdenes (`CommandBus`).
- **Fase 2 (Completada):** Economía, Recolección, Graneros, Almacenes, Granjas, Construcción de Edificios y Generación de Prestigio.
- **Fase 3 (Completada):** Población, Cuartel, Establo, Taller de Asedio, Triángulo Táctico, Unidades Míticas, Avance de Edades, Patrocinadores y Decretos Tácticos.
- **Fase 4 (Completada):** IA Rival por Prioridades (Fácil / Normal / Difícil), Niebla de Guerra, Defensas (Murallas, Puertas y Torres) y Condiciones de Victoria/Derrota.
- **Fase 5 (Completada):** Árbol de Tecnologías, Civilizaciones Asimétricas (Griegos, Egipcios, Nórdicos), Variedad de Mapas `260x260 m` con Biomas Hexagonales KayKit, Mercado con Caravanas de Llamas, Pantalla Inicial 3D y Sala Flexible hasta 5 Jugadores.
- **Fase 6 (Actual):** Diseño Sonoro, Música Dinámica y Audio Espacial 3D.
- **Fase 7 (Siguiente):** Multijugador LAN (PC y Android vía `ENetMultiplayerPeer`).
