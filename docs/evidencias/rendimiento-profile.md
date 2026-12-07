# Evidencia de rendimiento en modo `profile` (`RNF-REN-05`, `PA-14`)

Guía reproducible para medir y documentar que el scroll, la navegación y la sincronización en segundo plano no bloquean la interfaz.

## 1. Optimizaciones ya aplicadas en el código

- **SQLite en segundo plano:** `drift_flutter` (`driftDatabase(name: 'pokedex')`) ejecuta consultas y transacciones fuera del hilo principal.
- **Parseo GraphQL en isolate (`6.8`):** `PokemonRemoteDataSource` ejecuta el parseo JSON → DTO de catálogo, detalle y tabla de tipos mediante `Isolate.run(...)`.
- **Listas perezosas (`6.6`):** `GridView.builder` en catálogo/favoritos y `ListView.builder` acotado por lotes de 20 en movimientos.
- **Imágenes decodificadas al tamaño del contenedor (`6.5`, `6.4`):** `PokemonImage` aplica `memCacheWidth` y `memCacheHeight`, y usa `PokemonImageCacheManager` acotado a 300 imágenes / 30 días con precarga en lotes de 4.

## 2. Cómo ejecutar la medición

1. Conectar un dispositivo físico o emulador (nunca medir rendimiento en modo `debug`).
2. Ejecutar en modo `profile`:

```bash
flutter run --profile
```

3. Abrir **Flutter DevTools** (URL impresa en consola) y seleccionar la pestaña **Performance**.
4. Activar **Record** y ejecutar el escenario `PA-14`:
   - Disparar sincronización del catálogo (instalación limpia o deslizar hacia abajo para refrescar).
   - Mientras el indicador muestra **«Sincronizando»**:
     - Hacer scroll rápido arriba y abajo en el catálogo.
     - Cambiar entre las pestañas **Catálogo → Favoritos → Trivia → Catálogo**.
     - Abrir el detalle de un Pokémon y regresar.
5. Detener la grabación y revisar **Frame Chart**.

## 3. Criterios objetivo y capturas

| Métrica | Objetivo (60 fps) | Resultado observado |
|---|---|---|
| Tiempo de frame UI (p90) | < 16.6 ms | *(completar tras medir)* |
| Tiempo de frame Raster (p90) | < 16.6 ms | *(completar tras medir)* |
| Jank durante `syncCatalog()` | Sin congelamientos | *(completar tras medir)* |

Guardar las capturas de **Frame Chart** y **Memory** en esta carpeta (`docs/evidencias/`) y enlazarlas desde el `README.md`.
