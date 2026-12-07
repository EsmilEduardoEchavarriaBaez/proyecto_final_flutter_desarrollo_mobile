# ADR 0004: Restauración remoto → local (`OF-19` a `OF-21`) y reintentos con *backoff*

- **Estado:** Aceptada
- **Requisitos relacionados:** `OF-15`, `OF-19`, `OF-20`, `OF-21`, `PS-10`, `PS-11`, `PS-12`, `RNF-RES-02`, `PA-16`

## Contexto

1. **Integridad de datos (`OF-19` a `OF-21`, `PA-16`):** si una fila de `pokemon_table` o `pokemon_type_table` se altera localmente (por ejemplo, editando la base SQLite con un inspector durante la evaluación), la aplicación debe detectar la discrepancia y restaurar el valor oficial de PokeAPI sin borrar ni alterar nunca los datos propios del usuario (`favorite_table`, `trivia_result_table`, `trivia_answer_table`, `achievement_table`).
2. **Resiliencia ante fallos transitorios (`RNF-RES-02`, `OF-15`):** las peticiones GraphQL pueden fallar por cortes breves o *timeouts*, pero PokeAPI impone un límite estricto de 100 peticiones/hora por IP, por lo que no se debe reintentar indefinidamente ni ante `HTTP 429`.

## Decisión

### 1. Mecanismo de detección y restauración (`PS-12`)

**Comparación campo por campo contra PokeAPI** en `PokemonRepositoryImpl.verifyCatalogIntegrity()`:

- Se lee una instantánea de `pokemon_table` + `pokemon_type_table` (`PokemonLocalDataSource.readAllWithTypes()`).
- Se recorren las páginas del catálogo remoto (`limit: 50`) y se compara cada campo derivado de PokeAPI (`dexNumber`, `name`, `generation`, `baseTotal`, `heightDm`, `weightHg`, `imageUrl` y lista ordenada de `types`).
- Solo las filas que difieren se reescriben mediante `upsertAll` (`insertAllOnConflictUpdate` sobre `pokemon_table`, sin usar `DELETE` en `pokemon_table`).
- **Disparadores (`OF-20`):**
  - Al reconectar a `ServiceStatus.online` y cada 30 minutos mediante `syncLifecycleProvider`.
  - Al forzar actualización manual (pull-to-refresh / «Reintentar»).
  - Al abrir un Pokémon cuyo detalle ya no está vigente (`watchDetail` ejecuta `saveDetail`, que también actualiza `pokemon_table` con `upsert`).

### 2. Reintentos con *backoff* exponencial (`RNF-RES-02`)

Todas las llamadas remotas en `PokemonRepositoryImpl` (`fetchPage`, `fetchDetail`, `fetchTypeChart`) pasan por `retryWithBackoff`:

- Máximo **3 intentos** con espera exponencial (`1 s`, `2 s`).
- Solo se reintentan errores transitorios (`NetworkFailure`, `TimeoutFailure`, `ServerFailure`, `GraphQLFailure(partial: true)`).
- **Nunca se reintentan** `RateLimitFailure` (`HTTP 429`) ni `GraphQLFailure(partial: false)`.
- Mientras espera un reintento, `PokemonRepositoryImpl` notifica `onRetryStateChanged(true)` para que `SyncRepositoryImpl` exponga `SyncState.waitingRetry` al indicador global.

## Alternativas consideradas

| Alternativa | Ventajas | Desventajas |
|---|---|---|
| **Comparación por campos + `upsertAll` selectivo** *(elegida)* | Sin columnas extra ni migraciones de esquema; solo escribe filas realmente alteradas; nunca dispara `ON DELETE CASCADE` sobre favoritos. | Recorre el catálogo paginado cuando se ejecuta la verificación (acotado a reconexión/30 min para cuidar la cuota). |
| **Borrar `pokemon_table` y descargar desde cero** | Simple. | Dispara `ON DELETE CASCADE` y puede dejar la UI vacía si se corta la red (`OF-04`). |
| **Hash por fila almacenado en BD** | Permite comparar una sola columna. | PokeAPI GraphQL no devuelve un hash ni ETag por fila, por lo que igual obliga a descargar todos los campos para recalcularlo. Con ~1,025 filas en `pokemon_table`, comparar campo por campo en memoria tarda < 5 ms, evita colisiones y no requiere añadir una columna ni una migración v4 de Drift. |

## Verificación manual (`PA-16`)

1. Sincronizar el catálogo con conexión.
2. Marcar al menos un Pokémon como favorito y jugar una partida de trivia.
3. Editar el nombre o `base_total` de una fila en `pokemon_table` con un inspector de SQLite (`pokedex.sqlite`).
4. Volver a la app con conexión y reconectar o deslizar para actualizar (`verifyCatalogIntegrity()` / `syncCatalog(force: true)`).
5. Comprobar que el nombre y los datos del Pokémon vuelven a los valores de PokeAPI y que favoritos, puntuaciones y logros siguen intactos.
