# Sadi CNC Professional — Stage 1 Foundation Architecture

Status: **architecture contract / in progress**  
Branch: `rebuild/android-cadcam-foundation-2026-12-23`  
Baseline: `3621785cda5fff2b29172a095079203b767d4385`  
Platform: Android ARM64, phone-first; Xiaomi 13T is the primary device target.

This document defines the first rebuild boundary. It does not claim that CAD, CAM, simulation, STEP import, or machine post-processing is implemented.

## Product constraints

- The workpiece viewport is the primary workspace and should use the available phone screen. Tool panels are compact, floating, collapsible, and opened on demand.
- Touch rotation, pinch zoom, and pan are first-class interactions.
- Visual language: graphite/black, restrained gold, glass-like panels, and raised controls with clear pressed/active states.
- All work remains on this isolated rebuild branch. Existing main, reference, backup, STEP, and CAM experiment branches are read-only sources.
- No APK is built in this stage. No production G-code, machine transfer, or automatic execution is permitted.
- Features must be labelled planned, in development, experimental, validated, or limited. A menu item is not an implemented feature.

## Target module boundaries

| Module | Owns | Must not own |
|---|---|---|
| `app` | Application startup, dependency composition, lifecycle | CAD algorithms or CAM rules |
| `ui` | QML screens, viewport layout, touch interaction, panels | Persistent domain state or geometry algorithms |
| `core` | Stable IDs, units, result/error types, domain contracts | Qt Quick presentation details |
| `projects` | Project metadata, schema version, migrations, backup/restore | Rendering and toolpath algorithms |
| `geometry` | CAD document operations, import, topology, measurements | QML objects or machine-specific G-code |
| `rendering` | Viewport camera, GPU/render backend adapters, display buffers | Owning authoritative CAD geometry |
| `cam` | Stock/fixture/tool/operation domain and future toolpath services | Controller-specific formatting |
| `machine` | Machine configuration, axes, limits, controller identity | Guessing machine capabilities from a model label |
| `post` | Versioned controller/machine-specific output adapters | CAM geometry or unverified machine assumptions |
| `diagnostics` | Structured logs, timings, performance snapshots | Blocking UI work |

### Dependency rules

1. UI depends on application-facing services and presentation models, not on OCCT internals.
2. Geometry and CAM depend on core value types; neither depends on QML.
3. Rendering consumes immutable display buffers and camera state; it does not own the source CAD document.
4. Project persistence serializes versioned domain data through explicit DTOs. UI controls never write storage directly.
5. Machine configuration is independent of post formatting. A post is selected only for an exact, verified machine/controller/software profile.
6. Cross-module dependencies are introduced through narrow interfaces and constructor injection, not global singletons.

## Asynchronous geometry contract

- Expensive import, meshing, topology preparation, picking preparation, and measurement must run outside the GUI thread.
- A geometry document is owned by its worker/service thread. Mutable OCCT objects never cross into QML or the GUI thread.
- Requests and results carry a monotonically increasing document-generation ID. Results for an old or closed document are discarded.
- Worker outputs are immutable, compact value payloads: typed mesh buffers, stable topology IDs, bounds, progress, diagnostics, and measurement results.
- All QML-facing model mutations and notifications occur on the model's owning GUI thread.
- Every long operation has explicit progress, cancellation, completion, and error states. No busy-waiting or nested event-loop pumping.
- Threading is not added speculatively: first create tests for stale-result rejection, cancellation, and lifecycle.

## Viewport contract

- The viewport is the dominant full-screen surface; panels must not permanently consume large areas.
- Camera state (rotation, zoom, pan, projection) is separate from CAD document state.
- Touch gestures update camera state only; they must not trigger geometry recomputation.
- Renderer implementations are adapters behind a stable display-buffer interface. Candidate backends (current QPainter item, Qt Quick 3D, custom scene graph/QRhi) must be benchmarked on the target phone before choosing one.
- No renderer migration is accepted on theoretical performance claims alone.

## Project persistence contract

- Existing QSettings projects are legacy input and must remain readable during migration.
- New project data uses an explicit schema version and migration path.
- Writes use temporary files plus atomic replacement where the platform supports it; source geometry is never deleted if saving fails.
- Backup/restore includes manifest, source models, and project-owned metadata; restore verifies checksums before activation.
- A failed migration or restore must leave the previous project data intact.
- Persistence tests must cover fresh project, legacy read, migration, interrupted write, backup, checksum mismatch, and restore.

## Test and evidence strategy

### Host-side automated tests
- Establish CTest and Qt Test (or a small dependency-free test target where Qt Test is unavailable).
- Test stable IDs, units, schema versioning, migration, atomic-write behavior, generation-ID filtering, cancellation state, and error propagation.
- Keep fixtures small and deterministic. CAD truth fixtures and CAM golden files are introduced only with their corresponding implementation.

### Android/device acceptance
- Build success is necessary but does not prove phone behavior.
- Record device model, Android version, build SHA, cold/warm startup, viewport frame-time p50/p95/max, memory after model open, and touch response.
- Validate on Xiaomi 13T before marking UI/rendering or performance work as validated.
- No APK artifact is requested or produced in Stage 1 unless the user separately approves a build gate.

## Stage 1 delivery gates

1. Architecture boundaries and dependency rules documented.
2. Existing source inventory mapped to target modules without deleting or rewriting working code.
3. Host test runner configured and at least one test executes in CI.
4. Project schema v1 and migration design documented; no destructive migration.
5. Build remains reproducible; no changes to protected branches.
6. Diff is reviewed and branch head is reported. Device validation and APK remain separate approval gates.

## Current implementation status

| Capability | Status |
|---|---|
| Android Qt 6 / C++ / QML shell | existing baseline |
| Modular architecture contract | documented in this commit |
| CAD geometry engine | planned; not implemented in this branch |
| STEP import | planned for a later gated phase |
| Asynchronous geometry worker | planned; not implemented |
| Versioned project persistence | planned; current store is QSettings metadata |
| CAM toolpath generation | planned; not implemented |
| Stock-removal / collision simulation | planned; not implemented |
| Siemens Post Processor | planned; not implemented or validated |
| Executable G-code | explicitly out of scope |

## Immediate next implementation slice

After this architecture contract, the next small change should establish a host-side test target and test the current project-store behavior before changing persistence. Then split the source into module directories while preserving behavior. Only after those checks should schema-versioned persistence and asynchronous geometry services be introduced.
