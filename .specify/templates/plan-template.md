# Implementation Plan: [FEATURE]

**Branch**: `[###-feature-name]` | **Date**: [DATE] | **Spec**: [link]
**Input**: Feature specification from `/specs/[###-feature-name]/spec.md`

**Note**: This template is filled in by the `/speckit.plan` command. See `.specify/templates/plan-template.md` for the execution workflow.

## Summary

[Extract from feature spec: primary requirement + technical approach from research]

## Technical Context

<!--
  ACTION REQUIRED: Replace the content in this section with the technical details
  for the project. The structure here is presented in advisory capacity to guide
  the iteration process.
-->

**Language/Version**: [e.g., Python 3.11, Swift 5.9, Rust 1.75 or NEEDS CLARIFICATION]  
**Primary Dependencies**: [e.g., FastAPI, UIKit, LLVM or NEEDS CLARIFICATION]  
**Storage**: [if applicable, e.g., PostgreSQL, CoreData, files or N/A]  
**Testing**: [e.g., pytest, XCTest, cargo test or NEEDS CLARIFICATION]  
**Target Platform**: [e.g., Linux server, iOS 15+, WASM or NEEDS CLARIFICATION]
**Project Type**: [e.g., library/cli/web-service/mobile-app/compiler/desktop-app or NEEDS CLARIFICATION]  
**Performance Goals**: [domain-specific, e.g., 1000 req/s, 10k lines/sec, 60 fps or NEEDS CLARIFICATION]  
**Constraints**: [domain-specific, e.g., <200ms p95, <100MB memory, offline-capable or NEEDS CLARIFICATION]  
**Scale/Scope**: [domain-specific, e.g., 10k users, 1M LOC, 50 screens or NEEDS CLARIFICATION]

## Constitution Check

*GATE: Must pass before Phase 0 research. Re-check after Phase 1 design.*

*Derivadas de `.specify/memory/constitution.md` v1.0.0. Marcar cada puerta como
PASS / FAIL / N/A con una línea de justificación. Un FAIL sin entrada en
Complexity Tracking bloquea la fase de investigación.*

| # | Puerta | Principio | Estado |
|---|--------|-----------|--------|
| 1 | No se carga ni ejecuta ninguna extensión en formato binario nativo (APK/Dalvik); los paquetes son portables e interpretados | I | |
| 2 | Toda capacidad nueva expuesta a extensiones pasa por la API anfitriona, con timeout, techo de memoria y rate limiting del lado del host | I | |
| 3 | Ni la UI ni el dominio importan tipos, errores o símbolos del motor JS; el dominio es testeable con dobles | II | |
| 4 | La funcionalidad es utilizable sin que el usuario configure fuentes ni repositorios; estado vacío, estado de error y fallback están especificados y sin jerga | III | |
| 5 | Si toca el lector o la carga de imágenes, declara sus presupuestos (frame budget, p95 de primera página, precarga, techo de caché) y cómo se miden | IV | |
| 6 | La UI consume únicamente tokens del sistema de diseño; ninguna animación sin función semántica; densidad adaptada a la plataforma objetivo | V | |
| 7 | Todo flujo es completable con teclado y con mando, con foco visible, contraste AA y semántica para lector de pantalla | VI | |
| 8 | Los datos nuevos son locales, exportables en la copia de seguridad, y no introducen dependencia de ningún servidor propio ni telemetría por defecto | VII | |
| 9 | Las pruebas se escriben primero; hay prueba de contrato si cambia la API de extensiones y migración probada si cambia el esquema | VIII, IX | |


## Project Structure

### Documentation (this feature)

```text
specs/[###-feature]/
├── plan.md              # This file (/speckit.plan command output)
├── research.md          # Phase 0 output (/speckit.plan command)
├── data-model.md        # Phase 1 output (/speckit.plan command)
├── quickstart.md        # Phase 1 output (/speckit.plan command)
├── contracts/           # Phase 1 output (/speckit.plan command)
└── tasks.md             # Phase 2 output (/speckit.tasks command - NOT created by /speckit.plan)
```

### Source Code (repository root)
<!--
  ACTION REQUIRED: Replace the placeholder tree below with the concrete layout
  for this feature. Delete unused options and expand the chosen structure with
  real paths (e.g., apps/admin, packages/something). The delivered plan must
  not include Option labels.
-->

```text
# [REMOVE IF UNUSED] Option 1: Single project (DEFAULT)
src/
├── models/
├── services/
├── cli/
└── lib/

tests/
├── contract/
├── integration/
└── unit/

# [REMOVE IF UNUSED] Option 2: Web application (when "frontend" + "backend" detected)
backend/
├── src/
│   ├── models/
│   ├── services/
│   └── api/
└── tests/

frontend/
├── src/
│   ├── components/
│   ├── pages/
│   └── services/
└── tests/

# [REMOVE IF UNUSED] Option 3: Mobile + API (when "iOS/Android" detected)
api/
└── [same as backend above]

ios/ or android/
└── [platform-specific structure: feature modules, UI flows, platform tests]
```

**Structure Decision**: [Document the selected structure and reference the real
directories captured above]

## Complexity Tracking

> **Fill ONLY if Constitution Check has violations that must be justified**

| Violation | Why Needed | Simpler Alternative Rejected Because |
|-----------|------------|-------------------------------------|
| [e.g., 4th project] | [current need] | [why 3 projects insufficient] |
| [e.g., Repository pattern] | [specific problem] | [why direct DB access insufficient] |
