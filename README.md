# Pokédex Flutter Offline-First

Proyecto final de **Desarrollo de Aplicaciones Móviles** (PUCMM): una Pokédex
hecha con Flutter que obtiene el catálogo de la API GraphQL de
[PokeAPI](https://pokeapi.co/docs/graphql), lo guarda en una base de datos
local y sigue funcionando sin conexión.

Este documento describe la **versión final del proyecto**: arquitectura por
capas, persistencia local, integración con GraphQL, funcionamiento offline,
sincronización con reconexión automática, trivia, tarjeta compartible y guía
de verificación en vivo.



## Cómo ejecutar

Requisitos: **Flutter 3.44** (Dart 3.12) y un emulador o dispositivo Android o
iOS.

```bash
flutter pub get
```

```bash
flutter run
```


## Arquitectura

### Organización por funcionalidades

Cada funcionalidad (*feature*) tiene su propia carpeta con las tres capas. Lo
que comparten todas vive en `core`.

```
lib/
├── main.dart                      Punto de entrada (sin `await` bloqueantes)
├── app/
│   ├── app.dart                   MaterialApp, temas claro/oscuro e i18n
│   ├── app_settings_provider.dart Preferencias de tema e idioma
│   └── main_shell.dart            Navegación principal (Favoritos, Catálogo, Trivia)
├── core/                          Compartido por todas las funcionalidades
│   ├── cache/                     Caché de imágenes en disco acotada y precarga
│   ├── database/                  Base local (Drift v4): tablas y provider
│   ├── debug/                     Interruptor de simulación de API caída (PA-08)
│   ├── error/                     Errores tipados (`Failure`)
│   ├── logging/                   Logs de red `[PokeAPI]` en consola (debug)
│   ├── network/                   Cliente GraphQL, health check y simulador
│   ├── retry/                     Reintentos con backoff exponencial
│   └── share/                     Exportación y envío de Pokémon Card PNG
├── features/
│   ├── pokemon/                   Catálogo, detalle, favoritos, trivia y ranking
│   │   ├── pokemon_dependencies.dart   Inyección de dependencias
│   │   ├── domain/
│   │   │   ├── entities/               Pokemon, PokemonDetail, Filter, Sync, Trivia
│   │   │   ├── filter/                 Reglas de filtrado y ordenación
│   │   │   ├── trivia/                 Lógica de partida, puntaje y logros
│   │   │   ├── repositories/           Contratos (Pokemon, Favorite, Sync, Trivia, Filter)
│   │   │   └── usecases/               WatchFilteredPokemon
│   │   ├── data/
│   │   │   ├── local/                  Acceso a Drift y SharedPreferences
│   │   │   ├── remote/                 Consultas GraphQL, DTO y acceso a PokeAPI
│   │   │   ├── mappers/                Conversión DTO ↔ fila ↔ entidad
│   │   │   ├── sync/                   `SyncCoordinator` (sin duplicar descargas)
│   │   │   └── repositories/           Implementaciones de repositorios
│   │   └── presentation/
│   │       ├── providers/              Estado reactivo, ciclo de vida y reconexión
│   │       ├── pages/                  Catálogo, Detalle, Favoritos, Trivia y Ranking
│   │       └── widgets/                Tarjetas, filtros, silueta, detalle y Pokémon Card
│   ├── connectivity/              Indicador global Online / Offline / Sin servicio
│   │   ├── connectivity_dependencies.dart
│   │   ├── domain/                     ConnectivityStatus y contrato
│   │   ├── data/                       Implementación con connectivity_plus
│   │   └── presentation/               Provider, indicador y franja de datos locales
│   └── settings/                  Ajustes (tema, idioma, caché y depuración)
│       └── presentation/               SettingsPage y botón de acceso en AppBar
└── l10n/                          Localizaciones español (`app_es.arb`) e inglés (`app_en.arb`)
```

### Las tres capas

| Capa | Responsabilidad | Puede depender de |
|---|---|---|
| `domain` | Entidades y contratos de los repositorios. Dart puro. | Nada |
| `data` | Implementa los contratos: base local, API remota, DTO y mappers. | `domain`, `core` |
| `presentation` | Widgets y estado de la pantalla. | `domain`, `core` |

```mermaid
flowchart LR
    presentation --> domain
    data --> domain
    dependencies[archivo de dependencias] --> data
    dependencies --> domain
    presentation -. recibe el repositorio por su contrato .-> dependencies
```

- `presentation` **no importa** nada de `data`, ni de GraphQL, ni de Drift.
  Recibe el repositorio por su contrato (`PokemonRepository`).
- El archivo `*_dependencies.dart` de cada funcionalidad es el único que conoce
  las clases concretas de `data`: crea la implementación y la entrega como
  contrato mediante un provider de Riverpod.
- Estas reglas se comprueban automáticamente en
  [`test/architecture_test.dart`](test/architecture_test.dart).

### Flujo de datos

La interfaz nunca recibe la respuesta de la red. La red escribe en la base
local y la interfaz observa la base:

```mermaid
flowchart LR
    API[(PokeAPI GraphQL)] -->|página de 50| Remote[PokemonRemoteDataSource]
    Remote -->|PokemonDto| Repo[PokemonRepositoryImpl]
    Repo -->|upsert| DB[(Base local Drift)]
    DB -->|Stream de filas| Repo
    Repo -->|Stream de Pokemon| Provider[pokemonListProvider]
    Provider --> UI[PokemonListPage]
```

La pantalla observa dos providers distintos:

| Provider | Qué contiene | Para qué lo usa la pantalla |
|---|---|---|
| `pokemonListProvider` | Los Pokémon guardados en la base local | Pintar la lista |
| `catalogSyncProvider` | El estado de la sincronización (en curso, error, terminada) | Barra de progreso, mensaje de error y «Reintentar» |

### Tecnologías (`RNF-MAN-04`)

| Paquete | Justificación y uso |
|---|---|
| `drift` + `drift_flutter` | Base de datos local SQLite tipada con consultas reactivas (`Stream`), transacciones atómicas y migraciones versionadas en hilo secundario. |
| `flutter_riverpod` | Manejo de estado reactivo e inyección de dependencias sustituibles para pruebas y desacople por capas. |
| `graphql` | Cliente GraphQL ligero para consultar PokeAPI (`v1beta2`) con `FetchPolicy.noCache` (la caché persistente es SQLite). |
| `connectivity_plus` | Detección en tiempo real del estado de red del dispositivo para el indicador global y la reconexión automática. |
| `cached_network_image` | Carga y visualización de sprites/artwork integrados con la caché en disco y respaldo visual ante ausencia de red. |
| `flutter_cache_manager` | Política explícita de caché de imágenes en disco (`pokedex_images`: máx. 300 objetos, vigencia de 30 días) y precarga en segundo plano. |
| `shared_preferences` | Persistencia clave-valor de búsqueda, filtros, ordenación (`RF-FIL-04`), tema e idioma (`RF-COM-05`, `RF-COM-06`) sin migraciones SQLite. |
| `share_plus` | Exportación y envío nativo de la tarjeta infográfica «Pokémon Card» en formato PNG (`RF-COM-01`, `RF-DET-10`). |
| `intl` | Soporte oficial de internacionalización (`AppLocalizations` en español e inglés para `RF-TRV-06` y ajustes). |

## Modelo de datos local

Base SQLite (`pokedex.sqlite`) definida con Drift en
[`lib/core/database/`](lib/core/database). Esquema actual: **v4**.

| Grupo | Tablas | Para qué |
|---|---|---|
| Catálogo | `pokemon_table` | Número, nombre, generación, total base, altura, peso e imagen |
| Tipos | `type_table`, `pokemon_type_table`, `type_matchup_table` | Tipos normalizados (con su `slot`) y tabla de efectividad 18 × 18 |
| Detalle | `stat_table`, `ability_table`, `pokemon_ability_table`, `move_table`, `pokemon_move_table`, `evolution_table`, `form_table`, `form_type_table`, `form_move_table`, `egg_group_table`, `pokemon_egg_group_table` | Se llenan al abrir el detalle de un Pokémon (incluidos movimientos por variante en `form_move_table`) |
| Usuario | `favorite_table`, `trivia_result_table`, `trivia_answer_table`, `achievement_table` | Datos propios; la sincronización nunca los toca |
| Metadatos | `sync_metadata_table` | Estado de cada recurso: `pokemon_catalog`, `type_chart` y `pokemon_detail:<id>` |

- **Sin duplicados:** las llaves son los ids de PokeAPI y se guardan con
  *upsert*; las relaciones de un Pokémon (tipos, estadísticas, movimientos...)
  se reemplazan completas dentro de la misma transacción.
- **Índices:** nombre, generación y total base en `pokemon_table`, tipo en
  `pokemon_type_table`, y `(pokemon_id, version_group)` / `(form_id, version_group)`
  en movimientos. Los usan la búsqueda, los filtros y el orden.
- **Migraciones:** de v1 a v2 se reconstruye el catálogo conservando favoritos;
  de v2 a v3 se agregan `form_table.shiny_image_url` y `evolution_table.item`;
  de v3 a v4 se crea `form_move_table` sin perder datos; todo lo comprueba
  `test/core/database_migration_test.dart`.

## Estrategia de sincronización

Resumen de la estrategia elegida (el detalle y las alternativas están en el
[ADR 0002](docs/adr/0002-estrategia-de-sincronizacion-del-catalogo.md)):

1. **La base local manda.** La interfaz siempre muestra lo que hay guardado.
2. **Descarga completa y paginada.** Se pide el catálogo en páginas de 50
   (`limit` / `offset`) y cada página se guarda en cuanto llega, así la lista
   crece mientras se descarga.
3. **Solo cuando hace falta.** Al abrir la app se sincroniza si nunca se
   completó una descarga o si la última tiene más de 24 horas. El usuario puede
   forzarla con «Reintentar» o deslizando la lista hacia abajo.
4. **Reanudable.** Antes de cada página se guarda el avance (`next_offset`). Si
   la descarga se corta, el siguiente intento continúa donde se quedó.
5. **Los errores no borran datos.** Si falla, se registra `failed`, lo ya
   guardado se conserva y se muestra el mensaje con «Reintentar».
6. **Una a la vez.** `SyncCoordinator` evita dos descargas simultáneas.
7. **Reconexión automática e integridad (`PA-07`, `PA-09`, `PA-16`).**
   `syncLifecycleProvider` detecta la recuperación de red
   (`offline | serviceUnavailable → verifying → online`) y dispara la
   sincronización sin acción del usuario; además, tanto la verificación
   periódica (`verifyCatalogIntegrity`) como la apertura de un detalle con red
   (`verifyPokemonIntegrity`) restauran datos del catálogo alterados localmente
   sin tocar favoritos ni trivia ([ADR 0004](docs/adr/0004-restauracion-remoto-a-local-y-backoff.md)).

```mermaid
sequenceDiagram
    participant UI as Pantalla
    participant C as CatalogSyncController
    participant R as PokemonRepositoryImpl
    participant DB as Base local
    participant API as PokeAPI

    UI->>C: observa catalogSyncProvider
    C->>R: syncCatalog()
    R->>DB: ¿última sincronización vigente?
    alt vigente (menos de 24 h)
        R-->>C: no hace nada
    else hace falta sincronizar
        loop cada página de 50
            R->>DB: guarda avance (syncing, next_offset)
            R->>API: página (limit, offset)
            API-->>R: Pokémon
            R->>DB: upsert
            DB-->>UI: el Stream emite la lista actualizada
        end
        R->>DB: completed + fecha
    end
```

Cómo comprobarlo a mano:

1. Abrir la app con conexión y esperar a que termine la barra de progreso.
2. Activar el modo avión: la lista sigue visible y el indicador pasa a
   «Sin conexión».
3. Cerrar la app por completo y abrirla de nuevo, todavía sin conexión: el
   catálogo aparece igual.

### Filtros y orden

`PokemonLocalDataSource.watchAll(filter:)` resuelve en SQL la búsqueda por
nombre (`LIKE`, con los comodines escapados), los tipos (basta con uno de los
elegidos), las generaciones y el orden: número, nombre o total base (de mayor a
menor). La página del catálogo trae altura, peso y estadísticas, así el orden
por total base funciona sin red.

### Detalle bajo demanda

El catálogo se descarga completo; el detalle de cada Pokémon, solo cuando se
abre (`PokemonRepository.watchDetail`):

1. El stream emite lo guardado en la base local, o `null` si no hay nada.
2. Si no hay detalle o tiene más de 24 horas, se pide a PokeAPI en segundo
   plano con una sola consulta (`PokemonDetail`). La primera vez se descarga
   también la tabla de tipos (`TypeChart`), una sola vez.
3. La respuesta se valida y se guarda en una transacción; la pantalla la
   recibe porque la base cambió.
4. Si falla y no hay nada guardado, el stream emite el `Failure` para que la
   pantalla muestre el error. Si ya había un detalle, se sigue mostrando: se
   registra `failed` en los metadatos sin borrar la fecha de la última descarga
   buena.
5. Si dos pantallas piden el mismo Pokémon a la vez, comparten una sola
   descarga.

Decisiones sobre los datos (`PokemonDetailMapper`):

| Dato | Decisión |
|---|---|
| Efecto de una habilidad | Texto en español; si no hay, el resumen en inglés. Máximo 160 caracteres, sin partir palabras |
| Disparador de una evolución | PokeAPI da varias formas según el juego; se toma la principal: nivel, objeto, intercambio, amistad u hora, en ese orden |
| Movimientos | Todos los version groups, en el orden de PokeAPI; por defecto muestra el último version group y el método `level-up` (`RF-DET-05`). Si uno se repite en el mismo version group y método, queda el de menor nivel |
| Formas | Las variantes de la especie (regionales, mega, gigamax) con sus tipos, imagen shiny y movimientos propios (`RF-DET-08`) |
| Daño por tipo | El producto de los multiplicadores contra cada tipo del Pokémon |

Limitaciones: la cadena evolutiva solo incluye Pokémon que ya están en el catálogo local (llave foránea).

### Consultas GraphQL y errores

Las consultas están en
[`pokemon_queries.dart`](lib/features/pokemon/data/remote/pokemon_queries.dart)
y piden solo los campos que se guardan; las imágenes se leen con
`sprites(path: ...)` para no descargar el JSON completo de sprites. Cada
consulta y su resultado se escriben en la consola de depuración con el prefijo
`[PokeAPI]`.

Todas pasan por `runPokeApiQuery`, que traduce los errores, y por
`retryWithBackoff` (`lib/core/retry/`), que reintenta automáticamente fallos
transitorios con *backoff* exponencial (`1 s`, `2 s`, máximo 3 intentos) sin
reintentar `HTTP 429` ni consultas GraphQL rechazadas. La última columna indica
qué devuelve `isRetryable`:

| Situación | Failure | ¿Reintentable? |
|---|---|---|
| La petición no llegó al servidor | `NetworkFailure` | Sí |
| Más de 10 s sin respuesta | `TimeoutFailure` | Sí |
| HTTP 429 | `RateLimitFailure` | No |
| Otro error HTTP | `ServerFailure` | Sí |
| Errores de GraphQL sin datos | `GraphQLFailure` | No |
| Datos con errores (respuesta parcial) | `GraphQLFailure(partial: true)` | Sí |
| Respuesta con otra forma | `GraphQLFailure` | No |

Una respuesta parcial o inválida nunca se guarda, así que no pisa datos
válidos.

### Tarjeta compartible («Pokémon Card»)

Desde la pantalla de detalle (`RF-COM-01`, `RF-DET-10`), el botón de compartir
abre una vista previa infográfica (`PokemonShareCard`) con colores derivados de
los tipos del Pokémon, métricas, estadísticas base, habilidades y debilidades,
capturada como imagen PNG mediante `RepaintBoundary` y compartida con
`share_plus`.

## Trivia y logros

La trivia funciona completamente sin conexión sobre el catálogo guardado en la base local (`TriviaScoring` en `lib/features/pokemon/domain/trivia/trivia_scoring.dart`):

- **Umbral mínimo para jugar (`RF-TRV-05`):** se requieren al menos **20 Pokémon** descargados en la base local; si hay menos, la pantalla muestra un mensaje explicativo.
- **Formato de partida (`RF-TRV-01`, `RF-TRV-02`):** silueta oculta con `ColorFiltered` (se revela al responder), 4 opciones por pregunta y temporizador de **15 segundos** por pregunta.
- **Puntuación (`RF-TRV-02`):**
  - Respuesta incorrecta o tiempo agotado: **0 puntos**.
  - Respuesta correcta: **100 puntos base** + bono de rapidez de hasta **50 puntos** proporcionales al tiempo restante (`100 + round(50 * restante / 15 s)`).
- **Umbrales de logros (`RF-TRV-04`):**

| Logro | Condición de desbloqueo |
|---|---|
| `firstGame` | Completar al menos **1 partida** (`gamesPlayed >= 1`) |
| `fiveInARow` | Alcanzar una racha de **5 aciertos seguidos** (`longestStreak >= 5`) |
| `perfectGame` | Acertar **todas las preguntas** de la partida (`correctAnswers == totalQuestions`) |
| `tenGames` | Completar **10 partidas** (`gamesPlayed >= 10`) |

- **Internacionalización (`RF-TRV-06`, `RF-COM-05`):** textos disponibles en español (`lib/l10n/app_es.arb`) e inglés (`lib/l10n/app_en.arb`), configurables desde Ajustes junto al tema claro/oscuro/sistema (`RF-COM-06`). La persistencia de filtros y preferencias está documentada en [ADR 0003](docs/adr/0003-persistencia-de-filtros-y-preferencias.md).

## Declaración de uso de IA (§17.6)

Durante el desarrollo se utilizaron asistentes de IA como apoyo para revisión de arquitectura, generación de esqueletos de pruebas unitarias/de widget, auditoría de requisitos y redacción de documentación técnica. Todo el código integrado fue revisado, probado (`flutter analyze`, `flutter test` y `test/architecture_test.dart`) y comprendido por los integrantes del equipo.

## Guía de verificación en vivo (`PA-08`, `PA-13`, `PA-16`)

> Ejecutar la demostración funcional en modo `debug` (`flutter run`) para que estén visibles los logs `[PokeAPI]` en consola (`PA-02`, `PA-08`) y el interruptor de depuración.

- **Simulación de API caída con red activa (`PA-08`):** abrir **Ajustes → Depuración → Simular API caída (depuración)** (`OutageSimulationSwitch`). Mientras está activo, el *health check* responde no disponible, el indicador muestra **Servicio no disponible** (nunca *Online*), los datos locales se conservan y al solicitar actualización se registran los reintentos con *backoff* exponencial (`1 s`, `2 s`) en consola con prefijo `[PokeAPI]`.
- **Inspector de base de datos (`PA-09`, `PA-13`, `PA-16`):** abrir **Android Studio → App Inspection → Database Inspector** (seleccionando el proceso activo y la base `pokedex.sqlite`), o bien usar **Flutter DevTools** (extensión de Drift) o `adb shell sqlite3` en emulador para:
  - Contar registros por tabla antes y después de tres sincronizaciones consecutivas (`PA-13`).
  - Inspeccionar `sync_metadata_table` antes y después de interrumpir la sincronización (`PA-09`).
  - Alterar una fila en `pokemon_table` (por ejemplo, `name`) y abrir el detalle del Pokémon con red activa para ver la restauración automática desde PokeAPI sin afectar `favorite_table`, `trivia_result_table` ni `achievement_table` (`PA-16`).

## Evidencias y cierre

- Guía de medición en modo `profile` (`RNF-REN-05`): [docs/evidencias/rendimiento-profile.md](docs/evidencias/rendimiento-profile.md).
- Decisiones de arquitectura documentadas: [ADR 0001](docs/adr/0001-base-local-como-unica-fuente-de-lectura.md), [ADR 0002](docs/adr/0002-estrategia-de-sincronizacion-del-catalogo.md), [ADR 0003](docs/adr/0003-persistencia-de-filtros-y-preferencias.md) y [ADR 0004](docs/adr/0004-restauracion-remoto-a-local-y-backoff.md).
