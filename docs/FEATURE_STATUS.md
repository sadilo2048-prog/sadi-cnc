# Sadi CNC Professional — Verified Feature Inventory

This inventory reflects source inspection only. It is not a claim that every feature has passed device testing.

## Implemented in the inspected source
| Area | Source-backed implementation | Validation status |
|---|---|---|
| Android app shell | Qt 6 / QML app, ARM64 APK workflow, package id org.sadi.cnc | Prior APKs built; current rebuild branch not yet built |
| STEP import | OCCT STEPControl_Reader, TransferRoots, shape validation | Implemented; synchronous |
| Mesh generation | BRepMesh_IncrementalMesh, triangle extraction | Implemented; synchronous; 250,000 triangle guard |
| Topology mapping | Face/edge collections and triangle-to-face index mapping | Implemented |
| 3D viewport | Custom MeshView QQuickPaintedItem / QPainter renderer | Implemented; preserve as baseline |
| View gestures | Drag rotate, pinch zoom/pan, reset/center controls | Implemented; device regression required |
| Face/edge picking | Brute-force ray/triangle and ray/edge-segment checks | Implemented; no BVH acceleration |
| Measurements | Exact OCCT distance, circle radius/diameter, face area/center, edge length/type metadata | Implemented; synchronous |
| Multi-edge measurement | Select up to 12 edges and compute pairwise distances | Implemented; up to 66 synchronous OCCT pairs after close |
| Project storage | QSettings metadata, private copied STEP source file, project list/rename/open | Implemented; no schema version/migration |
| CAM setup | Machine/controller text, axis count, units, work offset, stock dimensions | Metadata only; machine profile unverified |
| Tool library | Per-project tool metadata add/remove/list | Implemented; not connected to toolpath generation |
| Edge diagnostics | Structural counts and consistency checks | Implemented; not a true scroll/frame-time profiler |

## Explicitly not implemented / placeholder UI
- STEP assembly navigation and component tree.
- DXF import (dashboard text mentions DXF, but the file dialog accepts STEP/STP only).
- Geometric angle measurement.
- Edge length tool as a dedicated measurement action (edge metadata computes length, but menu item is disabled).
- Surface area as a dedicated measurement action (face metadata computes area, but menu item is disabled).
- Wall thickness analysis.
- Vertex/midpoint/center snapping (UI says these will be connected later).
- Real CAD editing tools.
- 2D/2.5D/3D toolpath generation.
- Stock removal simulation and material visualization.
- Machine kinematics, axis travel limits and collision detection.
- Controller-specific postprocessor and executable G-code generation.
- G-code editor with syntax highlighting, line operations, undo/redo and toolpath linkage.
- Project archive/export/import and portable backup.
- Automated geometry, persistence, rendering and device performance regression suite (only the first isolated EdgeSelectionModel unit suite has been added).

## Important validation gaps
- No current compile/test result for the C++ edge-model prototype because manual Actions dispatch was blocked by expired GitHub browser sign-in.
- No current APK artifact for this branch.
- No Xiaomi 13T measurement of picker scroll latency, render frame time, memory or thermal behavior.
- No verified Siemens 808D/808DT machine/controller configuration. No postprocessor should emit production code until the exact controller mode and machine configuration are confirmed.
