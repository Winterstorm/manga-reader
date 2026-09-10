# MangaReader — Contexto para agentes

> Nombre de trabajo. Aún **sin decidir el nombre definitivo**, y hay que decidirlo
> antes de generar el proyecto Flutter: condiciona el package id de Android, el
> bundle id de Apple y el título de la constitución.

Lector de manga y cómics en Flutter, multiplataforma completa, con ecosistema de
extensiones propio. El usuario viene de Tachiyomi y usa Mihon a diario: quiere su
funcionalidad con una experiencia visual y de usabilidad muy superior.

## Autoridad

`.specify/memory/constitution.md` (v1.0.0, ratificada 2026-09-10) es la fuente de
verdad. Nueve principios; tres NO NEGOCIABLES (I, III, VIII). Este fichero deriva
de ella y **no puede contradecirla**. Ante conflicto, gana la constitución.

## Decisiones cerradas — no reabrir sin enmendar la constitución

1. **Extensiones portables en JavaScript** sobre motor embebido (QuickJS vía
   `flutter_qjs` o equivalente). **Nunca APKs** de Tachiyomi/Mihon/Keiyoushi: es
   bytecode Dalvik y eliminaría iOS, macOS, Windows y Linux de forma
   irreversible. Se adopta el *modelo* de repos de Keiyoushi (índice JSON remoto,
   extensiones versionadas por fuente, instalar/actualizar/desinstalar/ajustar
   desde dentro de la app), no su formato binario.
2. **Sandbox estricto**: toda E/S de una extensión pasa por una API anfitriona
   explícita (HTTP con rate limiting del host, preferencias con ámbito propio,
   parseo HTML/JSON). Sin acceso a ficheros, a la biblioteca ni a credenciales.
   Timeout y techo de memoria por ejecución.
3. **Dominio agnóstico al runtime**: interfaz `SourceRepository`; ni la UI ni el
   dominio conocen el motor JS.
4. **Online con descarga para leer offline.** Biblioteca, progreso y descargas
   son datos locales de primera clase, exportables. Sin backend propio.
5. **Arranque en vacío resuelto**: MangaDex empotrada y activa desde el primer
   arranque, más un repo preconfigurado. Gestionar extensiones es avanzado, nunca
   obligatorio.
6. **Distribución fuera de tiendas**: sideload de APK, F-Droid propio, binarios
   de escritorio firmados desde CI. No se asume Play Store ni App Store.
7. **Inspiración de layout: Steam Big Picture** — hero, estanterías
   horizontales, escaparate curado, foco explícito. **Adaptada, nunca copiada**:
   su lenguaje es para mando a 3 m, no para un móvil a 30 cm. Sí tiene sentido
   literal en un target TV/escritorio con mando.

Descartadas y por qué: host Kotlin cargando APKs de Keiyoushi (Android-only,
mata la multiplataforma); cliente de Suwayomi-Server (exige servidor encendido,
rompe el uso offline en movilidad).

## Metodología

Spec-Driven Development con GitHub Spec Kit. Orden obligatorio:

```
/speckit-constitution  → hecho (v1.0.0)
/speckit-specify       → siguiente
/speckit-clarify       → recomendado antes de plan
/speckit-plan
/speckit-tasks
/speckit-implement
```

Opcionales de calidad: `/speckit-checklist` (tras plan), `/speckit-analyze`
(tras tasks). Ninguna funcionalidad se implementa sin spec y plan escritos.

Las plantillas de `.specify/templates/` ya están alineadas con la constitución:
- `plan-template.md` tiene las **9 puertas** del Constitution Check.
- `spec-template.md` exige rellenar **Estados Vacíos/Errores/Fallbacks** y
  **Presupuestos No Funcionales**.
- `tasks-template.md`: las pruebas **no son opcionales** (Principio VIII), y
  define las etiquetas `[TEST] [CONTRACT] [MIGRATION] [DESIGN] [A11Y] [EMPTY] [PERF]`.

## Estado actual

- [x] Repo git inicializado, spec-kit instalado (`--ai claude`)
- [x] Constitución v1.0.0 ratificada y propagada a las 3 plantillas
- [x] `.gitignore` para Flutter multiplataforma
- [ ] Nombre definitivo del producto
- [ ] Proyecto Flutter generado (`flutter create`) — **no existe todavía**
- [ ] Primera spec

**Siguiente paso recomendado**: `/speckit-specify` sobre el **motor de
extensiones y el contrato de la API de fuentes**. Razón: es el Principio I, es la
decisión más irreversible, y si sale mal invalida todo lo construido encima. La
UI aesthetic se va a iterar decenas de veces y conviene hacerlo sobre una capa de
fuentes que ya devuelva datos reales, no sobre mocks.

## Entorno verificado (2026-09-10)

| Herramienta | Versión |
|---|---|
| Flutter | 3.41.7 stable (Dart 3.11.5) |
| JDK | 21.0.11 (JBR) |
| Android SDK | presente en `~/Library/Android/sdk` |
| git | 2.50.1 |
| specify (spec-kit) | instalado en `~/.local/bin/specify` |

`gh` **no** está instalado (no lo necesita spec-kit; sí lo necesitaría
`/speckit-taskstoissues`). Flutter tiene una actualización pendiente.

## Convenciones

- **Documentación de specs y constitución: en español.** Código, identificadores,
  nombres de fichero, mensajes de commit y comentarios: **en inglés**.
- Presupuestos del Principio IV (p95 < 1500 ms primera página, arranque < 2000 ms,
  precarga 3+1, frame budget según refresco) son **objetivos razonados, no
  medidos**. Validar contra un Android de gama baja real antes de la primera
  release y ajustar con bump MINOR.
- Sin valores mágicos de color, tamaño o duración en la UI: todo sale de los
  tokens del sistema de diseño (Principio V).
- Las pruebas nunca tocan la red ni fuentes reales: respuestas grabadas.
