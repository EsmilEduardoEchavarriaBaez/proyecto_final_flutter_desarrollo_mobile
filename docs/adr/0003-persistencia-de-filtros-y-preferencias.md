# ADR 0003: Persistencia de filtros y preferencias de usuario con `shared_preferences`

- **Estado:** Aceptada
- **Requisitos relacionados:** `RF-FIL-04`, `RF-COM-05`, `RF-COM-06`, `RNF-MAN-04`

## Contexto

La aplicación necesita conservar entre sesiones:

1. Los filtros, el texto de búsqueda y el criterio de ordenación elegidos en el catálogo (`nameQuery`, `types`, `generations`, `sort`), cumpliendo `RF-FIL-04`.
2. Las preferencias visuales del usuario: tema (`system` / `light` / `dark`, `RF-COM-06`) e idioma (`es` / `en` / sistema, `RF-COM-05`).

El proyecto ya cuenta con una base de datos relacional local en SQLite mediante Drift (`AppDatabase`) para el catálogo, detalle, favoritos y trivia.

## Decisión

Usar `shared_preferences` para guardar los filtros del catálogo (detrás del contrato `FilterPreferences` en `domain/` con implementación `SharedPrefsFilterPreferences` en `data/local/`) y las preferencias de tema e idioma (`AppSettingsNotifier`).

## Alternativas consideradas

| Alternativa | Ventajas | Desventajas |
|---|---|---|
| **`shared_preferences`** *(elegida)* | Almacenamiento clave-valor ligero, sin migraciones de esquema Drift, fácil de inicializar antes o al arrancar la UI y totalmente aislado en pruebas con `SharedPreferences.setMockInitialValues` o repositorios falsos. | Agrega una dependencia oficial de Flutter (`shared_preferences`). |
| **Tabla `user_preferences_table` en Drift** | Sin dependencia adicional. | Obliga a subir `schemaVersion` y escribir migraciones cada vez que se añade una preferencia simple; mezcla ajustes efímeros de interfaz con datos relacionales del dominio. |

## Consecuencias

- **Separación clara:** Drift almacena exclusivamente datos estructurados del dominio (catálogo, detalle, favoritos, resultados y logros de trivia); `shared_preferences` almacena preferencias clave-valor de interfaz.
- **Sin conflictos de migración:** añadir o cambiar ajustes de UI no requiere nuevas versiones del esquema SQLite.
- **Desacoplamiento:** la presentación de filtros depende solo del contrato `FilterPreferences`, por lo que cambiar de almacenamiento en el futuro no afecta a widgets ni pruebas de presentación.
