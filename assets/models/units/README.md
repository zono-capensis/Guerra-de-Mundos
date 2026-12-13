# Modelos 3D de Unidades (`.glb`)

Coloca aquí archivos `.glb` (glTF binario) optimizados para **Mobile / Low Poly** para reemplazar automáticamente el modelo procedural PBR de cada unidad sin tocar código.

## Nombres de archivo esperados
- `aldeano.glb` (altura aprox. `1.65 m`)
- `hoplita.glb` (altura aprox. `1.85 m`)
- `arquero.glb` (altura aprox. `1.75 m`)
- `caballeria.glb` (altura aprox. `2.35 m`)
- `catapulta.glb` (altura aprox. `2.30 m`)
- `minotauro.glb` (altura aprox. `2.55 m`)
- `anubita.glb` (altura aprox. `2.45 m`)
- `valquiria.glb` (altura aprox. `2.50 m`)

## Convenciones automáticas de `CargadorModelosGLB`
- **Escala y suelo:** el cargador normaliza la altura al valor objetivo y apoya la base en `Y = 0`.
- **Tintado por equipo:** cualquier malla cuyo nombre contenga `bando`, `team`, `banner`, `capa`, `escudo` o `flag` recibe automáticamente el material PBR del color de equipo (`tela_bando`).
- **Animaciones (`AnimationPlayer`):** nombra los clips exactamente como `Idle`, `Walk`, `Attack` y `Work`. `ComponenteAnimacionVisual` los reproducirá automáticamente según el estado de la unidad.
