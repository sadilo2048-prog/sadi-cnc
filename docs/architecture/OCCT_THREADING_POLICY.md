# OCCT Threading and Job Queue Policy

## Decision
Use one dedicated geometry worker thread and serialize all OCCT operations initially. Do not run multiple OCCT readers, meshing jobs, topology queries or measurements concurrently against shared process configuration or shared topology.

The purpose of the worker is to keep the GUI responsive, not to maximize parallel OCCT throughput. A single worker is the safe first migration from the current synchronous implementation.

## Why
The current importer:
- prepares OCCT resources and sets process environment variables;
- uses the legacy STEPControl_Reader::ReadFile / TransferRoots flow;
- performs BRepMesh_IncrementalMesh and extracts topology in the same synchronous call;
- stores TopoDS_Face and TopoDS_Edge collections inside the importer;
- performs exact BRepExtrema measurements from invokable methods.

The current implementation is synchronous and serialized on the GUI thread. Moving these operations into several independent workers without changing the STEP API and global configuration model would introduce avoidable thread-safety risks.

OCCT's STEP guide documents a modern concurrent STEP translation path only when each operation uses its own DESTEP_Parameters and shape-fix parameters. It explicitly warns that the legacy Interface_Static SetCVal/SetIVal/SetRVal flow mutates process-global state and must not be relied on in multithreaded code. The current source uses STEPControl_Reader and does not yet use the modern per-call parameter API.

## Worker ownership
- GeometryWorker is a QObject moved to one QThread.
- It owns the active OCCT document and all TopoDS shapes.
- All OCCT calls are made serially in that worker's event loop.
- The GUI-facing StepImporter/GeometryController does not directly read or mutate worker-owned TopoDS data.
- The worker emits immutable DTOs: mesh buffers, topology summaries, dimensions, edge/face metadata, measurement results, error strings and progress.
- The GUI receives results through queued connections and applies them to QML-facing properties/models.
- The edge selection QAbstractListModel remains on the GUI thread.

## Job protocol
Each request contains:
- monotonically increasing document generation ID;
- job ID;
- operation type;
- source URL or stable topology identifiers;
- cancellation token / interruption state.

The worker checks cancellation before and after each expensive OCCT phase:
1. source copy and validation;
2. STEP read / transfer;
3. shape validation and bounds;
4. meshing;
5. mesh and topology extraction;
6. BVH construction;
7. result publication.

A request for a newer document invalidates results from older generations. A late result must never overwrite the currently active document. If an OCCT call cannot be interrupted safely mid-operation, cancellation is cooperative at phase boundaries and the UI must communicate that the current phase is finishing.

## Measurement queue
- Exact OCCT measurements run on the same worker queue, after import/picking preparation jobs.
- A batch of 66 pairwise measurements is one queued batch with progress and cancellation checkpoints between pairs.
- No OCCT calls run from QML loops.
- Do not use parallel map/reduce on TopoDS shapes until a separate OCCT version/API concurrency audit and stress test proves it safe.

## Future concurrency
Only consider multiple geometry workers after:
- switching to the documented per-call STEP parameter API;
- removing or isolating all process-global OCCT configuration;
- confirming thread-safety of each specific algorithm and data structure used;
- running stress tests on independent shapes with repeated import/measure/clear cycles;
- measuring a real benefit on Android without memory pressure or thermal throttling.

## Sources
- OCCT STEP translation guide: https://github.com/Open-Cascade-SAS/OCCT/blob/master/dox/user_guides/step/step.md
- OCCT release notes / thread safety: https://github.com/Open-Cascade-SAS/OCCT/releases
- Qt worker-object pattern: https://doc.qt.io/qt-6/qthread.html
- Qt threads and QObjects: https://doc.qt.io/qt-6/threads-qobject.html
- Qt queued synchronization: https://doc.qt.io/qt-6/threads-synchronizing.html
