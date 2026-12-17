# Sadi CNC Professional — Rebuild Architecture

Status: research and architecture baseline. This document does not authorize changes to the reference branch or replacement of currently working geometry/rendering code.

## Non-negotiable constraints
- Android-first, phone-first, ARM64 APK.
- All work remains on `rebuild/architecture-audit-2026-12-17` or a later child branch created from it.
- Never edit or merge into `main`, the reference branch, or backup branches during rebuild.
- Preserve the current STEP import/topology and current 3D renderer until a replacement passes the same regression suite and on-device A/B benchmarks.
- Do not emit machine-ready G-code until the exact FP4ME machine configuration, Siemens 808D/808DT controller variant, options, axis configuration, units, offsets, tool-change behavior, and postprocessor semantics are verified against the machine documentation and a safe prove-out procedure.
- Keep source/repository artifacts in GitHub; keep durable project decisions in the private Notion CNC page.

## Current baseline (verified from source)
- Qt 6 / QML shell; C++ `MeshView`, `StepImporter`, `ProjectStore`.
- `MeshView` is a custom `QQuickPaintedItem` renderer using QPainter and a normalized triangle/edge cache.
- `StepImporter` uses OCCT STEP reader, BRep meshing, topology extraction, edge sampling, face/edge information and exact OCCT distance operations.
- `ProjectStore` uses QSettings for project metadata, CAM setup and tools; STEP files are copied into app-private project storage.
- The current model is synchronously imported and triangulated; QML receives large QVariantLists of scalar coordinates.
- Picking currently scans all triangles for the nearest surface and all sampled edge segments for the nearest visible edge.
- Multi-edge selection currently uses QML ListModel and a ListView; geometry distance calculations are synchronous after the picker closes.
- CAM setup/tool metadata exists, but source inspection did not find a toolpath generator, stock-removal simulation, machine collision simulation or postprocessor.
- The repository currently has no dedicated automated regression test suite visible in its source tree.

## Target architecture

### 1. Application shell / UI
QML is presentation and interaction only. Split the current large Main.qml into focused components:
- AppShell / WorkspaceNavigation
- ViewportHost
- GeometrySelectionPanel
- MeasurementPanel
- ProjectBrowser / ProjectSettings
- MachineSetup / ToolLibrary
- ToolpathWorkspace (future)
- GCodeEditor (future)

Keep the current visual language as the baseline direction: graphite surfaces, restrained gold accents, translucent glass panels, large touch targets, right-side floating workspace rail, large viewport. UI restructuring must not change geometry semantics.

### 2. Geometry domain and worker boundary
Introduce a C++ geometry service with a worker-owned OCCT document:
- Worker thread owns STEP reader, TopoDS_Shape, face/edge topology, OCCT algorithms and expensive derived data.
- GUI thread owns QML-facing models and viewport presentation only.
- Requests carry a monotonically increasing document generation ID; stale worker results are discarded after a new model is opened or cleared.
- Worker returns immutable result payloads (mesh buffers, topology identifiers, dimensions, progress, diagnostics); no mutable OCCT shape or GUI object crosses threads.
- QAbstractItemModel changes and all QML-facing notifications are applied only on the model's owning GUI thread.
- Provide progress, cancellation, failure state, and explicit completion signals for import, meshing, picking preparation and measurement.
- Use low-priority worker execution where practical; avoid blocking the GUI thread or busy-wait/event-loop pumping.

### 3. Geometry data representation
- Replace scalar-heavy QVariantList transfer for large mesh payloads with compact typed buffers / immutable shared payloads.
- Keep stable topology indices so the same edge/face identifier maps to the original OCCT entity for the lifetime of a document generation.
- Precompute camera-independent triangle normals/material inputs and edge tessellation once.
- Precompute bounds and a spatial acceleration structure after import; rebuild only when geometry changes.
- Picking must preserve current visible-front-surface behavior and touch tolerance. A BVH broad phase may prune candidates, followed by exact triangle/segment tests.
- Consider OCCT's selection manager/BVH as a reference implementation or alternative; compare its integration cost against a small custom BVH because the app currently has a custom renderer rather than an OCCT AIS viewer.

### 4. Viewport / rendering
- Current renderer is the protected visual baseline, not the final assumed architecture.
- Benchmark three independent implementations before choosing: current QQuickPaintedItem, Qt Quick 3D, and custom Qt Quick Scene Graph/QRhi.
- Avoid relying on private/limited-compatibility rendering APIs without pinning Qt versions and maintaining a tested fallback.
- Target frame-time measurements and visual/selection parity on the actual Xiaomi 13T. No renderer migration solely from theoretical claims.

### 5. Selection list
- Move edge row data to a dedicated C++ QAbstractListModel with stable edge index and selected role.
- Build the model once per document generation, not on every open and again in onOpened.
- Tap updates only the selected role for one row; no geometry calculations, mesh updates, diagnostics sampling, or full-list rebuild during scroll.
- Use a minimal delegate and native ListView flick behavior. Do not add pointer observers or per-frame timers to the scroll path.
- Instrument scroll latency separately from geometry picking and viewport rendering.

### 6. Measurement
- Resolve selected stable topology IDs in the geometry worker.
- Run pairwise distance / circle / surface measurements off the GUI thread.
- Return structured results with units, witness points, validity and errors.
- Multi-edge pair count is n(n-1)/2; for the current 12-edge cap that is at most 66 pair operations. Batch and report progress; allow cancellation.
- Preserve current exact OCCT measurement behavior as the correctness oracle during optimization.

### 7. Project persistence and recovery
- Introduce a versioned project document schema and migration from current QSettings data.
- Use atomic writes for project manifests and copied source models.
- Include project export/import backup with source STEP, project metadata, CAM setup and tool library; verify checksums on restore.
- Never delete the only source STEP when a project save fails.
- Keep legacy projects readable through migration tests before changing storage.

### 8. CAM roadmap (separate from geometry rebuild)
- Phase A: stock/fixture definition and machine coordinate model.
- Phase B: validated 2.5D operations (face, pocket, contour, drilling) with explicit tool, feeds, speeds, stepdown, stepover and safety planes.
- Phase C: toolpath visualization and stock-removal simulation.
- Phase D: collision/clearance checks and operation verification.
- Phase E: controller-specific postprocessor with golden test programs and machine-owner validation.
- OpenCAMLib is a candidate geometry/toolpath library, not a complete CAM system; Android arm64 build, API coverage and LGPL compliance must be proven before adoption.
- Do not infer the correct post from the controller family name alone.

## Delivery phases and gates
1. Audit and baseline — inventory source, preserve branch ancestry, create regression assets and capture current device behavior.
2. Test harness — STEP fixtures, import/mesh counts, stable topology mapping, picking parity, measurement truth cases, project save/restore, performance telemetry.
3. Selection isolation — dedicated C++ model and no-work-on-scroll guarantee; prove scroll smoothness on device.
4. Geometry worker — async import and measurements with cancellation and generation-safe results.
5. Rendering benchmark — three isolated renderers; choose only from device evidence.
6. Project data and backup — versioned manifest, migration, export/import recovery.
7. UI rebuild — modular QML and polished phone-first workflow, preserving geometry tests.
8. CAM implementation — staged and gated independently; no production G-code before controller verification.

## Acceptance principles
- A successful CI build is not proof of correct behavior on the phone.
- Every change must have a testable acceptance criterion and a rollback point.
- Compare before/after on the same STEP fixtures and same device.
- No regression in model import, dimensions, edge/face counts, selection visibility, distance values, camera movement, save/restore, or touch usability.
