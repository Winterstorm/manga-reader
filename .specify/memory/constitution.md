<!--
SYNC IMPACT REPORT
==================
Version change: TEMPLATE (sin ratificar) → 1.0.0
Bump rationale: MAJOR inicial. Primera ratificación; se definen los nueve
principios fundacionales y las tres secciones normativas. No hay versión previa
con la que romper compatibilidad.

Principios definidos (todos nuevos):
  [PRINCIPLE_1] → I. Extensiones portables con sandbox estricto
  [PRINCIPLE_2] → II. El dominio es agnóstico al runtime
  [PRINCIPLE_3] → III. Utilizable sin configurar nada
  [PRINCIPLE_4] → IV. El lector es el producto
  [PRINCIPLE_5] → V. Excelencia visual con presupuesto medible
  (añadidos sobre el template de 5)
                  VI. Paridad de entrada y accesibilidad
                  VII. Local-first y soberanía de los datos
                  VIII. Test-first en dominio, motor y flujos críticos
                  IX. Contratos versionados y migraciones reversibles

Secciones añadidas:
  [SECTION_2] → Restricciones Técnicas
  [SECTION_3] → Flujo de Desarrollo y Puertas de Calidad
  Governance → completada

Secciones eliminadas: ninguna.

Plantillas y artefactos dependientes:
  ✅ .specify/templates/plan-template.md — "Constitution Check" reemplazado por
     las nueve puertas concretas derivadas de este documento
  ✅ .specify/templates/spec-template.md — revisado; añadidas secciones
     obligatorias de estado vacío/fallback y de presupuestos no funcionales
  ✅ .specify/templates/tasks-template.md — revisado; categorías de tarea
     alineadas con los principios V, VI, VIII y IX
  ⚠ README.md — pendiente: el repositorio aún no tiene README
  ⚠ CLAUDE.md — pendiente: se generará con /speckit-plan (update-agent-context.sh)

TODOs diferidos:
  TODO(PROJECT_NAME): "MangaReader" es un nombre de trabajo. Al fijar el nombre
  definitivo, sustituirlo aquí y bump PATCH.
  TODO(PERF_BUDGETS): los números del Principio IV y V son objetivos iniciales
  razonados, no medidos. Deben validarse contra un dispositivo Android de gama
  baja real y ajustarse con un bump MINOR antes de la primera release pública.
-->

# MangaReader Constitution

Lector de manga y cómics multiplataforma construido en Flutter sobre un
ecosistema de extensiones propio, portable y gestionable por el usuario.

Este documento define restricciones no negociables. Cuando una decisión de
diseño, un plan o una tarea entre en conflicto con un principio de aquí, gana
el principio; la alternativa es enmendar la constitución de forma explícita
según la sección *Governance*.

Las palabras MUST, MUST NOT, SHOULD y MAY se usan en el sentido de RFC 2119.

## Core Principles

### I. Extensiones portables con sandbox estricto (NO NEGOCIABLE)

Las fuentes de contenido se distribuyen como paquetes portables interpretados
(JavaScript sobre un motor embebido tipo QuickJS), nunca como binarios nativos
por plataforma.

- El proyecto MUST NOT cargar, enlazar ni ejecutar extensiones empaquetadas como
  APK de Android (Tachiyomi / Mihon / Keiyoushi). Es bytecode Dalvik: adoptarlo
  eliminaría iOS, macOS, Windows y Linux del alcance de forma irreversible.
- El proyecto MUST adoptar el *modelo* de repositorios de Keiyoushi: un índice
  remoto en JSON, extensiones versionadas por fuente, y ciclo completo de
  instalación, actualización, desinstalación y ajustes por extensión ejecutado
  desde dentro de la aplicación. El usuario MUST poder añadir y quitar
  repositorios sin recompilar ni salir de la app.
- Toda entrada/salida de una extensión MUST pasar por una API anfitriona
  explícita y auditable: HTTP con rate limiting aplicado por el anfitrión,
  almacenamiento de preferencias con ámbito propio de la extensión, y utilidades
  de parseo de HTML/JSON. Una extensión MUST NOT tener acceso al sistema de
  ficheros, a la base de datos de la biblioteca, a las credenciales de trackers,
  ni a ninguna capacidad del dispositivo no mediada por esa API.
- Un fallo, un bucle infinito o un paquete malicioso MUST quedar contenido: se
  ejecuta con timeout y con techo de memoria, y su caída MUST NOT tumbar la app
  ni corromper datos del usuario.

Rationale: el formato de extensión es la decisión más irreversible del proyecto y
la mayor superficie de ataque. Se ejecuta código de terceros que el usuario
instala desde una URL arbitraria.

### II. El dominio es agnóstico al runtime

Existe una interfaz de dominio (`SourceRepository` y los modelos asociados) que
expresa las operaciones sobre fuentes —buscar, listar populares, obtener
detalles, listar capítulos, obtener páginas— sin referencia alguna al motor de
extensiones.

- La capa de UI y la de dominio MUST NOT importar, mencionar ni depender del
  motor JS, de sus tipos, ni de sus errores.
- Todo motor de fuentes MUST ser una implementación intercambiable detrás de esa
  interfaz. Debe ser posible sustituir el motor, o añadir un segundo backend,
  sin tocar una sola pantalla.
- El dominio MUST ser testeable con implementaciones falsas, sin motor JS ni red.

Rationale: el motor de extensiones es la pieza con más probabilidad de ser
reemplazada en un proyecto de largo plazo. Acoplar la UI a él convierte esa
sustitución en una reescritura.

### III. Utilizable sin configurar nada (NO NEGOCIABLE)

La app MUST ser útil en el primer arranque, sin que el usuario sepa qué es una
extensión ni un repositorio.

- MUST existir al menos una fuente por defecto funcional empotrada en el binario
  y activa desde el primer arranque.
- MUST venir con al menos un repositorio de extensiones preconfigurado.
- La gestión de extensiones es una capacidad avanzada, MUST NOT ser un requisito
  de entrada, y MUST NOT aparecer como paso obligatorio del onboarding.
- Ningún estado vacío sin salida: toda pantalla vacía, todo error de red y toda
  fuente caída MUST ofrecer al menos una acción concreta que devuelva al usuario
  a un camino útil, redactada sin jerga técnica.
- Toda spec de una funcionalidad de usuario MUST describir explícitamente su
  estado vacío, su estado de error y su fallback.

Rationale: la barrera real de Mihon no es su lector, es el arranque en vacío.
Éste es el diferenciador declarado del producto y por eso es principio, no
pulido posterior.

### IV. El lector es el producto

El rendimiento del lector es un requisito funcional duro, no una optimización
posterior. Presupuestos iniciales:

- Cambio de página sobre contenido ya precargado: sin frames perdidos. p99 de
  construcción y raster de frame por debajo del presupuesto del refresco del
  dispositivo (16.6 ms a 60 Hz, 8.3 ms a 120 Hz). El lector MUST respetar tasas
  de refresco altas donde existan.
- Primera página de un capítulo desde el toque, en red normal: p95 < 1500 ms.
- Precarga mínima de 3 páginas hacia delante y 1 hacia atrás, cancelable al
  cambiar de capítulo.
- Techo de caché de imágenes descomprimidas configurado explícitamente y
  verificado; las páginas MUST decodificarse a la resolución de presentación,
  nunca a resolución nativa completa.
- Arranque en frío hasta biblioteca interactiva: p95 < 2000 ms.
- El progreso de lectura MUST persistir de forma que un cierre abrupto del
  proceso no pierda más de una página.

Toda regresión medida contra estos presupuestos MUST bloquear la entrega de la
funcionalidad que la causó.

Rationale: el usuario pasa el 95% de su tiempo en el lector. Un jank ahí destruye
la percepción de calidad que persigue todo el resto del proyecto.

### V. Excelencia visual con presupuesto medible

La calidad visual es un requisito explícito y verificable, no decorativo.

- Existe un sistema de diseño único —tokens de color, tipografía, espaciado,
  elevación, curvas y duraciones de animación— y toda pantalla MUST consumirlo.
  Valores mágicos de color, tamaño o duración en el código de UI MUST NOT
  aparecer.
- Tematizado ambiental: la paleta de una vista de detalle SHOULD derivarse del
  color dominante de la portada, siempre pasando por una comprobación de
  contraste que MUST cumplir el Principio VI.
- Toda transición MUST tener propósito: comunicar jerarquía, origen o
  continuidad. Animación sin función semántica MUST NOT añadirse.
- La densidad y el tamaño de los objetivos MUST adaptarse a la plataforma y a la
  distancia de uso: táctil de cerca, escritorio con ratón y teclado, y sala con
  mando a distancia.
- La composición se inspira en Steam Big Picture —hero, estanterías
  horizontales, sensación de escaparate curado, foco explícito— adaptada, nunca
  copiada. El lenguaje de Big Picture está diseñado para mando a tres metros;
  trasladarlo literalmente a un móvil a treinta centímetros MUST NOT hacerse.
- La experimentación visual es parte del proceso y está permitida: los
  prototipos exploratorios MAY saltarse el sistema de diseño, pero MUST NOT
  llegar a la rama principal sin haberse reconducido a él.

Rationale: "aesthetic" sin criterios verificables degrada en gusto arbitrario y
en deuda visual. Los tokens y los presupuestos hacen la ambición auditable.

### VI. Paridad de entrada y accesibilidad

- Todo flujo completable con el dedo MUST ser completable con teclado y con
  mando, con orden de foco coherente e indicador de foco visible.
- Contraste mínimo WCAG AA (4.5:1 para texto normal, 3:1 para texto grande y
  para indicadores de foco) MUST cumplirse en todos los temas, incluido el
  tematizado ambiental del Principio V.
- Objetivos táctiles de al menos 44 px lógicos en móvil.
- Toda imagen y todo control MUST exponer semántica utilizable por lector de
  pantalla; los controles solo-icono MUST llevar etiqueta.
- El escalado de fuente del sistema MUST respetarse sin romper el layout.

Rationale: la paridad con mando y teclado no es solo accesibilidad, es un
requisito de producto derivado de tener escritorio y TV en el alcance. Las dos
necesidades se resuelven con el mismo trabajo.

### VII. Local-first y soberanía de los datos

- Biblioteca, progreso de lectura, categorías, ajustes y descargas son datos
  locales de primera clase. La app MUST funcionar completa sobre contenido ya
  descargado, sin red y sin ningún servidor del proyecto.
- El proyecto MUST NOT depender de un servicio operado por nosotros para
  ninguna funcionalidad principal.
- MUST existir exportación e importación de una copia de seguridad completa en
  un formato documentado y legible, con la que el usuario pueda migrar de
  dispositivo o abandonar la app.
- Telemetría: desactivada por defecto. Cualquier recolección MUST ser opt-in
  explícito, MUST explicar en lenguaje llano qué se envía, y MUST NOT incluir
  títulos leídos, fuentes usadas ni ningún identificador estable del usuario.
- Credenciales de trackers y de fuentes MUST guardarse en el almacén seguro de
  la plataforma, nunca en preferencias en claro, y MUST NOT ser accesibles a las
  extensiones.

### VIII. Test-first en dominio, motor y flujos críticos (NO NEGOCIABLE)

- Toda lógica de dominio y todo el motor de extensiones MUST desarrollarse
  escribiendo primero la prueba que falla.
- El contrato de la API de extensiones MUST tener un conjunto de pruebas de
  contrato, y una extensión de referencia sintética con la que ejercitarlo sin
  tocar la red.
- Estos cuatro flujos MUST tener prueba de integración verde en todo momento:
  añadir un repositorio e instalar una extensión; buscar y abrir un título;
  leer un capítulo de principio a fin conservando el progreso; descargar un
  capítulo y leerlo en modo avión.
- Las pruebas MUST NOT depender de la red ni de fuentes reales: se usan
  respuestas grabadas.
- Las pruebas de widget cubren estados vacíos, de carga y de error de cada
  pantalla, porque son exactamente lo que exige el Principio III.

Rationale: en un proyecto de largo plazo mantenido con poca gente, la suite de
pruebas es lo único que permite refactorizar sin miedo, y los parsers de fuentes
se rompen constantemente por causas externas.

### IX. Contratos versionados y migraciones reversibles

- La API que ven las extensiones MUST estar versionada con semver. Un cambio
  incompatible MUST incrementar MAJOR, y el anfitrión MUST rechazar con un
  mensaje claro las extensiones cuya versión requerida no soporta.
- El esquema de la base de datos local MUST tener migraciones versionadas,
  probadas hacia delante sobre datos reales de la versión anterior. Una
  migración que pueda perder datos del usuario MUST NOT entregarse sin una copia
  de seguridad automática previa.
- El formato de la copia de seguridad MUST estar versionado y MUST poder leer
  las versiones anteriores.

## Restricciones Técnicas

**Stack**: Flutter y Dart, canal stable. Motor de extensiones: JavaScript
interpretado y embebido. Persistencia local embebida, con migraciones
versionadas. Sin backend propio (Principio VII).

**Plataformas objetivo**: Android e iOS como primarias; macOS, Windows y Linux
como objetivo declarado. Ninguna decisión de arquitectura MAY excluir una
plataforma de Flutter sin enmendar esta constitución.

**Distribución**: fuera de las tiendas oficiales. Sideload de APK, repositorio
F-Droid propio y artefactos de escritorio firmados, generados por CI desde el
primer día. El proyecto MUST NOT asumir la aprobación de App Store ni de Play
Store, ni condicionar decisiones de producto a sus políticas.

**Buena ciudadanía de red**: rate limiting aplicado por el anfitrión y no
delegado a la extensión; User-Agent identificable; respeto de `Retry-After` y de
los límites publicados de cada API; caché de respuestas para no repetir
peticiones. El scraping agresivo o paralelizado sin límite MUST NOT
implementarse.

**Fuente por defecto**: MangaDex, por tener API pública documentada y límites de
uso explícitos (Principio III).

## Flujo de Desarrollo y Puertas de Calidad

El desarrollo sigue Spec-Driven Development con spec-kit. El orden es
`/speckit-specify` → `/speckit-clarify` → `/speckit-plan` → `/speckit-tasks` →
`/speckit-implement`, y ninguna funcionalidad se implementa sin spec y plan
escritos.

Puertas obligatorias antes de considerar una funcionalidad entregada:

1. La spec declara estado vacío, estado de error y fallback (Principio III).
2. La spec declara sus presupuestos no funcionales cuando toca el lector
   (Principio IV).
3. Las pruebas se escribieron primero y la suite completa está verde
   (Principio VIII).
4. La UI consume únicamente tokens del sistema de diseño (Principio V).
5. El flujo es completable con teclado y con mando, y cumple contraste
   (Principio VI).
6. Ninguna capacidad nueva se expuso a las extensiones sin pasar por la API
   anfitriona y sin prueba de contrato (Principios I y IX).
7. Si hay cambio de esquema, hay migración probada (Principio IX).

Las desviaciones MUST registrarse en la tabla *Complexity Tracking* del plan,
con la alternativa más simple que se rechazó y por qué. Una desviación sin
justificación escrita bloquea la entrega.

## Governance

Esta constitución prevalece sobre cualquier otra práctica, preferencia o
convención del proyecto.

**Enmiendas**: toda modificación MUST hacerse mediante `/speckit-constitution`,
MUST registrarse en el Sync Impact Report al inicio de este fichero, y MUST
propagarse a las plantillas dependientes en el mismo cambio. Una enmienda que
altere un principio marcado NO NEGOCIABLE MUST justificar por escrito qué
información nueva la motiva.

**Versionado**: semver sobre este documento.
- MAJOR: se elimina o se redefine un principio de forma incompatible.
- MINOR: se añade un principio o una sección, o se amplía materialmente una guía.
- PATCH: aclaraciones, redacción, corrección de erratas sin cambio semántico.

**Revisión de cumplimiento**: cada plan MUST superar el *Constitution Check*
antes de la fase de investigación y volver a superarlo tras el diseño. Cada
revisión de código MUST verificar las siete puertas de la sección anterior.

**Guía en tiempo de desarrollo**: `CLAUDE.md` en la raíz del repositorio recoge
el contexto operativo y las convenciones concretas; deriva de este documento y
MUST NOT contradecirlo.

**Version**: 1.0.0 | **Ratified**: 2026-09-10 | **Last Amended**: 2026-09-10
