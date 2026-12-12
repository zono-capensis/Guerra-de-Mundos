# Arquitectura y Reglas de Código (Godot 4 - Multiplataforma PC / Android)

## 1. Configuración Base Obligatoria del Proyecto
- **Motor de Renderizado:** `Mobile` (garantiza paridad visual y rendimiento óptimo tanto en Linux/Windows como al exportar a Android).
- **Resolución y Escalado UI:** Base `1280x720`, modo de estiramiento `canvas_items`, aspecto `expand`. Todos los botones deben tener tamaño cómodo para pantallas táctiles (mínimo 48x48 px).
- **Controles Táctiles / Ratón:** Activar `Emulate Touch From Mouse` en Project Settings. Todo el sistema de entrada debe responder a eventos táctiles/clic izquierdo sin depender de clics derechos ni hovers obligatorios, asegurando compatibilidad 100% entre PC y Android.

## 2. Principios de Arquitectura (Zero Código Espagueti)
- **Patrón de Órdenes (Command Pattern):** Ningún clic o toque mueve una unidad directamente. La interfaz o la IA emiten una estructura de datos `Orden` (ej. `OrdenMover`, `OrdenRecolectar`, `OrdenConstruir`, `OrdenAtacar`) hacia un `CommandBus` central. Esto permite que hoy lo controle un jugador local o una IA, y en la Fase 6 se envíen esas mismas órdenes por red local (`ENetMultiplayerPeer`).
- **Diseño Basado en Datos (Data-Driven):** Las estadísticas de unidades, edificios, civilizaciones, edades y tecnologías se almacenan en recursos personalizados de Godot (`.tres` heredando de `Resource`), nunca escritas dentro de la lógica de los scripts.
- **Composición sobre Herencia:** Las entidades 3D (`CharacterBody3D` o `StaticBody3D`) ensamblan nodos hijos independientes (`ComponenteSalud`, `ComponenteMovimiento3D`, `ComponenteSeleccionable`, `ComponenteInventario`, `ComponenteCombate`).
- **Desacoplamiento por Señales:** Prohibido usar rutas rígidas como `get_node("../../UI")`. Toda comunicación hacia la interfaz o sistemas globales pasa por un Autoload `EventBus`.
- **Tipado Estático Estricto:** Todo script en GDScript debe declarar tipos explícitos en variables, parámetros y retornos (`var salud_actual: float = 100.0`).

## 3. Estructura de Carpetas del Proyecto
res://
├── assets/
│   ├── models/          # Modelos 3D Low Poly (.glb / .gltf)
│   ├── materials/       # Materiales y texturas ligeras
│   ├── audio/           # Efectos y música
│   └── ui/              # Iconos y temas de interfaz
├── data/                # Fichas de datos (.tres)
│   ├── civilizations/   # Griegos, Egipcios, Nórdicos
│   ├── units/           # Aldeano, Hoplita, Arquero, etc.
│   ├── buildings/       # Centro Urbano, Casa, Cuartel, Templo
│   └── ages_patrons/    # Edades y Líderes/Patrocinadores históricos
├── src/
│   ├── autoload/        # Singletons (EventBus, CommandBus, ResourceManager, GameState)
│   ├── components/      # Nodos reutilizables (Salud, Movimiento3D, Seleccionable, etc.)
│   ├── entities/        # Escenas 3D completas (Unidades, Edificios, Recursos naturales)
│   ├── systems/         # Lógica global (CamaraRTS, Seleccion, Construccion, IA, FogOfWar)
│   └── ui/              # Pantallas y HUD táctil/PC
└── levels/              # Mapas jugables 3D

## 4. Reglas de Entrega para la IA Programadora (Antigravity)
- Indicar siempre la ruta exacta (`res://...`) donde crear o modificar cada archivo.
- Ningún script debe superar las 150-180 líneas; si crece más, dividirlo en un componente o clase auxiliar.
- Prohibido dejar placeholders vacíos o código incompleto; cada entregable debe poder ejecutarse en Godot sin errores de compilación.
