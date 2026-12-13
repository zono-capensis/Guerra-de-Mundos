# Modelos 3D de Edificios (`.glb`)

Coloca aquí archivos `.glb` (glTF binario) optimizados para **Mobile / Low Poly** para reemplazar automáticamente la arquitectura procedural PBR de cada edificio sin modificar escenas ni scripts.

## Nombres de archivo esperados
- `centro_urbano.glb` (altura aprox. `4.4 m`)
- `casa.glb` (altura aprox. `2.8 m`)
- `cuartel.glb` (altura aprox. `3.4 m`)
- `torre.glb` (altura aprox. `5.2 m`)
- `templo.glb` (altura aprox. `4.2 m`)
- `granero.glb` (altura aprox. `3.0 m`)
- `almacen.glb` (altura aprox. `2.8 m`)
- `granja.glb` (altura aprox. `0.45 m`)
- `establo.glb` (altura aprox. `3.2 m`)
- `taller_asedio.glb` (altura aprox. `3.3 m`)
- `muralla.glb` (altura aprox. `2.4 m`)
- `puerta.glb` (altura aprox. `3.0 m`)

## Convenciones automáticas de `CargadorModelosGLB`
- **Escala y suelo:** el cargador normaliza la altura según la tabla interna y apoya la base en `Y = 0`.
- **Tintado por equipo:** las mallas cuyo nombre contenga `bando`, `team`, `banner` o `flag` reciben automáticamente el material PBR del color de equipo (`tela_bando`).
- Si un archivo `.glb` aún no existe, el juego usa automáticamente el modelo cultural PBR correspondiente sin errores.
