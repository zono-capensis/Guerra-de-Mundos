<div align="center">
  <img src="icono.png" alt="Guerra de Mundos" width="128" />
  <h1>Guerra de Mundos</h1>
  <p><strong>RTS histórico 3D Low Poly multiplataforma (PC y Android) inspirado en <em>Age of Mythology</em></strong></p>

  <p>
    <img src="https://img.shields.io/badge/Godot-4.8%20(Mobile)-478CBF?logo=godotengine&logoColor=white" alt="Godot 4.8 Mobile" />
    <img src="https://img.shields.io/badge/GDScript-Tipado%20Est%C3%A1tico-355570" alt="GDScript Tipado Estático" />
    <img src="https://img.shields.io/badge/Plataformas-Linux%20%7C%20Windows%20%7C%20Android-2E8B57" alt="Plataformas" />
    <img src="https://img.shields.io/badge/Multijugador-LAN%20(ENet%20UDP)-B8860B" alt="Multijugador LAN" />
  </p>
</div>

> [!WARNING]
> **Aviso / Transparencia sobre IA y Uso No Comercial:** Este proyecto ha sido desarrollado mayoritariamente con asistencia de Inteligencia Artificial como un proyecto personal, experimental y educativo. **No tiene fines comerciales**, no pretende cobrar por su distribución ni suplantar, afiliarse o infringir los derechos de propiedad intelectual de obras o marcas registradas de terceros (como *Age of Mythology* u otros títulos que sirvieron únicamente como inspiración de género).

---

## Acerca del Proyecto

**Guerra de Mundos** es un juego de Estrategia en Tiempo Real (RTS) en 3D Low Poly con cámara diagonal elevada, diseñado desde cero en **Godot 4.8** con renderizador **Mobile** para ofrecer paridad visual y de jugabilidad tanto en escritorio (**Linux / Windows**) como en dispositivos táctiles (**Android**).

Incluye economía de 4 recursos, 3 civilizaciones asimétricas, avance de edades con Líderes/Patrocinadores históricos, unidades míticas, comercio dinámico con Caravanas de Llamas, IA rival adaptable en 3 dificultades, Niebla de Guerra, audio espacial 3D con música dinámica y **multijugador en red local (LAN) hasta 5 jugadores**.

---

## Características Principales

### Civilizaciones Asimétricas
| Civilización | Generación de Prestigio | Ventaja Principal | Unidad Mítica (Templo) |
| :--- | :--- | :--- | :--- |
| **Griegos** | Aldeanos asignados a venerar en Templos | Economía clásica equilibrada y tropas resistentes | **Minotauro** |
| **Egipcios** | Generación pasiva automática desde Monumentos/Templos | Edificios un 25% más económicos | **Anubita** |
| **Nórdicos** | Ganado directamente al combatir y eliminar enemigos | Infantería constructora y santuario de guerra | **Valquiria** |

### Economía, Edades y Guerra
- **4 Recursos:** Comida (arbustos, fauna cazable y granjas cultivables infinitas), Madera, Oro y **Prestigio**.
- **Edificios y Expansión:** Centro Urbano (fundable sobre **Asentamientos Neutrales** para ampliar el tope de población a `100`), Casa, Granero, Almacén, Granja, Templo, Cuartel, Establo, Taller de Asedio, **Mercado** (trueque dinámico + **Caravanas de Llamas**), Murallas trazables por tramo (convertibles a **Puertas** automáticas para aliados) y **Torres de Vigilancia**.
- **Triángulo Táctico y Combate:** Infantería (Hoplita), Arqueros, Caballería, Asedio (Catapulta) y Unidades Míticas con multiplicadores de daño por clase, tecnologías investigables y reparación de edificios.
- **Avance de Edades y Patrocinadores:** *Edad Arcaica → Clásica → Heroica*, eligiendo entre líderes históricos que otorgan bonificaciones pasivas, desbloquean unidades míticas y habilitan un **Decreto Táctico** de un solo uso sobre el mapa.

### Mapas y Biomas (`260 × 260 m`)
Terreno hexagonal construido con `MultiMeshInstance3D` (draw calls mínimos en Android), 4 Asentamientos Neutrales marcados en el minimapa topográfico y soporte para hasta **5 jugadores** en cualquier combinación (`1v1`, `1v2`, `2v2`, `2v3`, `5J FFA`):
- **Pradera** (`res://levels/mapa_prueba.tscn`): pradera mediterránea abierta con abundantes bosques, minas y fauna.
- **Paso Nevado** (`res://levels/mapa_paso_montana.tscn`): tierras nórdicas nevadas con cordillera central, pasos helados y árboles escarchados.
- **Oasis del Desierto** (`res://levels/mapa_valle_rio.tscn`): desierto dorado con río oasis turquesa y dos puentes estratégicos.

### Interfaz, Audio y Multijugador LAN
- **Pantalla Inicial 3D:** diorama animado en vivo con iluminación dorada, selector de bioma, sala flexible de 5 ranuras y **Modo QA** (recursos ilimitados y entrenamiento acelerado).
- **HUD Estilo *Age of Mythology*:** iconos 3D ortogonales renderizados y cacheados en memoria, selección múltiple agrupada con filtro por tipo, contador de aldeanos por recurso + botón de aldeanos ociosos y minimapa interactivo.
- **Audio Dinámico y Espacial 3D:** `GestorAudio` con buses `Master`, `Musica` y `SFX`, pool móvil de 10 voces `AudioStreamPlayer3D` con *cooldown* por evento, 21 efectos sintetizados/reemplazables (`22050 Hz / 16-bit`) y música modal con *crossfade* automático entre paz y combate.
- **Multijugador LAN (PC ↔ Android):** basado en `ENetMultiplayerPeer` (UDP puerto `7777`), lobby sincronizado de hasta 5 jugadores, ejecución autoritativa de órdenes por `@rpc`, IA ejecutada exclusivamente en el anfitrión y reconciliación periódica ligera a `4 Hz` (`0.25 s`).

---

## Controles (PC y Android)

| Acción | PC (Ratón / Teclado) | Android (Táctil) |
| :--- | :--- | :--- |
| **Seleccionar unidad / edificio** | Clic izquierdo | Toque corto (*tap*) |
| **Selección múltiple** | Arrastrar con clic izquierdo | Arrastrar con 1 dedo |
| **Mover / Recolectar / Atacar / Construir** | Clic derecho sobre objetivo o terreno | Toque corto / largo contextual |
| **Mover cámara** | `WASD` / Flechas / Bordes / Botón central | Arrastrar con 2 dedos / Minimapa |
| **Zoom de cámara** | Rueda del ratón | Pellizco (*pinch*) |
| **Rotar edificio / muralla 90°** | Tecla `R` o botón **Rotar** | Botón táctil **Rotar** |
| **Menú de Pausa / Opciones** | `Esc` o botón `☰` | Botón táctil `☰` |

---

## Arquitectura del Proyecto

El código sigue estrictamente tipado estático en GDScript, composición sobre herencia, diseño basado en datos (`.tres`), desacoplamiento por buses globales y un límite estricto de `<= 180` líneas por script (documentado en [`docs/arquitectura_y_reglas.md`](docs/arquitectura_y_reglas.md) y [`docs/gdd_maestro.md`](docs/gdd_maestro.md)):

```text
res://
├── assets/
│   ├── audio/           # Carpetas opcionales sfx/ y music/ (.ogg / .wav)
│   ├── materials/       # Shaders Mobile (terreno, agua, niebla, nieve)
│   ├── models/          # Modelos 3D Low Poly KayKit (.glb)
│   └── ui/              # Recursos visuales de interfaz
├── data/
│   ├── ages_patrons/    # Edades y patrocinadores históricos (.tres)
│   ├── buildings/       # Fichas de edificios (.tres)
│   ├── civilizations/   # Griegos, Egipcios y Nórdicos (.tres)
│   ├── technologies/    # Árbol de tecnologías y mejoras (.tres)
│   └── units/           # Fichas de unidades y unidades míticas (.tres)
├── docs/                # GDD maestro y reglas de arquitectura
├── levels/              # Mapas 3D jugables (Pradera, Paso Nevado, Oasis)
├── src/
│   ├── autoload/        # EventBus, CommandBus, ResourceManager, GameState,
│   │                    # CivilizacionManager, EdadManager, TecnologiaManager,
│   │                    # GestorAudio y RedLAN
│   ├── components/      # Nodos reutilizables (Salud, Movimiento3D, Combate, etc.)
│   ├── entities/        # Escenas 3D de unidades, edificios y recursos
│   ├── systems/         # Cámara RTS, Selección, Construcción, IA, Niebla, LAN, Audio
│   └── ui/              # Menú principal 3D, HUD táctil, Minimapa y Modales
└── tests/               # Suites automatizadas de QA y Multijugador LAN
```

---

## Requisitos y Ejecución

### Requisitos
- **Godot Engine 4.8+** (renderizador `Mobile`, física `Jolt Physics`).
- **Android (opcional):** plantillas de exportación de Godot 4.8 + Android SDK para generar el `.apk`.

### Abrir y Jugar desde el Editor
1. Clona este repositorio:
   ```bash
   git clone https://github.com/zono-capensis/Guerra-de-Mundos.git
   cd "Guerra de Mundos"
   ```
2. Abre `project.godot` en **Godot 4.8** y presiona `F5` (escena principal: `res://src/ui/menu_principal.tscn`).

### Jugar en Multijugador LAN (Wi-Fi / Hotspot)
1. Conecta los dispositivos (PC y/o Android) a la misma red Wi-Fi o zona Wi-Fi móvil.
2. En el dispositivo anfitrión, abre el menú principal y pulsa **Crear LAN**; verás tu **IP local** (puerto `7777`).
3. En cada jugador invitado, pulsa **Unirse LAN**, ingresa la IP del anfitrión y pulsa **Conectar**.
4. Cada jugador elige su civilización y equipo; el anfitrión selecciona el mapa y pulsa **¡A LA BATALLA!**.

---

## Pruebas Automatizadas (QA y Red LAN)

El repositorio incluye suites ejecutables en modo headless para validar integridad de scripts, biomas, economía, combate mítico, audio y multijugador loopback sobre `127.0.0.1`:

```bash
# Suite completa de QA (5 escenarios: Menú 5J, 3 Biomas, Economía/Combate Mítico/Mercado, Selección y Audio)
godot --headless --path . --script res://tests/test_qa_completo.gd

# Suite de Multijugador LAN Loopback (ENetMultiplayerPeer Host + Cliente, Lobby y RPCs)
godot --headless --path . --script res://tests/test_multijugador_lan.gd
```

---

## Roadmap

- [x] **Fase 1:** Mundo 3D, Cámara RTS diagonal, Navegación y Bus de Órdenes (`CommandBus`).
- [x] **Fase 2:** Economía, Recolección, Graneros, Almacenes, Granjas, Construcción y Prestigio.
- [x] **Fase 3:** Población, Combate, Triángulo Táctico, Asedio, Unidades Míticas, Edades y Decretos Tácticos.
- [x] **Fase 4:** IA Rival adaptable (Fácil / Normal / Difícil), Defensas (Murallas, Puertas, Torres), Niebla de Guerra y Victoria/Derrota.
- [x] **Fase 5:** Tecnologías, 3 Civilizaciones Asimétricas, 3 Biomas `260 × 260 m`, Mercado con Caravanas de Llamas, Diorama 3D y Sala hasta 5 Jugadores.
- [x] **Fase 6:** Diseño Sonoro procedural/reemplazable, Audio Espacial 3D con pool móvil y Música Dinámica.
- [x] **Fase 7:** Multijugador LAN multiplataforma (PC y Android vía `ENetMultiplayerPeer`).

---

## Créditos

- **Motor:** [Godot Engine 4.8](https://godotengine.org/)
- **Asistencia de Desarrollo e Ingeniería con IA:** **Antigravity** (Google Gemini)
- **Activos 3D Low Poly:** Paquetes de [KayKit](https://kaylousberg.itch.io/) (personajes, arquitectura medieval, naturaleza y terreno hexagonal).
