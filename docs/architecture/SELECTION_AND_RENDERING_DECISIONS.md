# Selection and Viewport Engineering Decisions

## Separate the four costs
The application has four independent performance paths that must not be conflated:

1. **Picker scrolling:** ListView input, flick physics, delegate creation/reuse, layout and model notifications.
2. **Geometry picking:** a tap on the 3D viewport invokes triangle and edge intersection work.
3. **Viewport rendering:** each repaint transforms and sorts triangles and draws every edge.
4. **Geometry computation:** STEP import/meshing, exact OCCT measurements and other topology operations.

The current picker dialog hides the MeshView while it is visible. Its ListView does not call pickEdgeAt() or pickTriangleAt() during a normal scroll. Therefore, a slow picker scroll is not explained by the O(triangles + edge segments) cost of a viewport tap. The two paths need separate timing evidence.

## Current picker path
- The dialog is hosted in Overlay.overlay.
- MeshView.visible is false while the dialog is visible.
- The ListView uses the C++ edge model, a 42 px delegate, two Text children and a TapHandler.
- Selecting a row updates only its selected role. Pairwise OCCT measurements happen only after the user chooses the explicit calculate-and-close action.
- The old QML path rebuilt 180 rows twice for one legacy open route (once before open and again in onOpened). The prototype now centralizes opening and resets one C++ model once before open.
- No geometry operation should run on the picker scroll/tap path.

## Scroll isolation experiment
Run the same list at 96, 180, 500, 2,000 and 10,000 rows, first with a static/synthetic model and then with a loaded STEP model. Repeat with the viewport hidden and visible. Record:
- dialog-open-to-first-row time;
- drag and flick duration;
- contentY movement and settle time;
- frame-time p50/p95/max;
- GUI-thread event-loop delay;
- row selection update latency.

Interpretation:
- If synthetic and STEP-backed lists both lag, focus on Qt Quick ListView, touch delivery, ScrollBar and Android input.
- If only the STEP-backed list lags, search for active geometry work, bindings, model signals or hidden viewport activity.
- If the list is smooth with viewport hidden but lags when visible, investigate render-thread/GPU contention.
- If row selection alone causes delay, profile model notifications, delegate bindings and selected-state propagation.
- Do not infer cause from screen recording alone unless touch-down/move/up timestamps or an equivalent trace are available.

## Geometry picking acceleration
Current pickEdgeAt() performs a full ray-vs-triangle scan to find the first visible surface, then a full scan of all sampled edge segments to find the closest candidate within the touch radius. pickTriangleAt() also scans all triangles. These are per-tap operations, not per-scroll operations.

Candidate design:
- Build a static triangle BVH and edge-segment BVH after geometry import.
- Keep the BVHs in normalized model coordinates; transform the camera ray into model coordinates for each tap. Camera rotation/zoom should not rebuild the trees.
- Triangle query: traverse ray/AABB candidates, then run the existing exact ray/triangle test on leaf primitives; preserve nearest front-surface depth.
- Edge query: traverse a ray-cone / radius-expanded AABB candidate set, then run the existing exact ray/segment distance and visibility-depth checks. Do not select hidden back-side edges.
- Store primitive-to-topology index mappings so the returned edge/face identifier still resolves to the same OCCT entity.
- Compare candidate result against the current brute-force picker on every fixture and a generated set of screen-space taps. The brute-force path remains a correctness oracle until parity is proven.

OCCT's built-in viewer selector is a useful reference: it organizes selectable objects, sensitive entities and complex sub-elements in multiple BVH levels. It may be a viable option if adopting the OCCT AIS viewer later, but it is not automatically a drop-in for the current custom MeshView renderer.

## Viewport rendering experiment
The existing QQuickPaintedItem is the protected baseline. Each paint currently:
- transforms every triangle to camera space;
- recalculates face normal and lighting;
- builds a temporary face vector;
- sorts faces by depth;
- projects and paints every face polygon;
- projects and paints every sampled edge path.

Benchmark separately:
1. Current QQuickPaintedItem baseline.
2. Qt Quick 3D with immutable mesh buffers and separate edge overlay.
3. Custom Qt Quick Scene Graph geometry or QSGRenderNode/QRhi renderer.

For each candidate, compare identical geometry and camera states, visual parity, edge visibility, face selection, frame-time p50/p95/max, memory, device thermal behavior and Android driver stability. Qt documents that QQuickPaintedItem uses an intermediate raster surface, while direct scene-graph nodes can avoid that extra step. QSGRenderNode/QRhi is lower-level and has compatibility/API constraints, so do not select it without a pinned Qt version and fallback.

## Threading rules
- Geometry worker owns OCCT document/topology and expensive calculations.
- GUI owns the C++ list model, QML state and viewport presentation.
- Worker returns immutable result payloads and generation IDs; stale generations are ignored.
- QAbstractItemModel API is only called on the model's owning thread. Queue row changes to GUI thread.
- No busy-wait, manual event-loop pumping or per-frame diagnostics inside the scroll path.

## Sources
- Qt Quick performance: https://doc.qt.io/qt-6.12/qtquick-performance.html
- Qt Scene Graph: https://doc.qt.io/qt-6/qtquick-visualcanvas-scenegraph.html
- Qt QSGRenderNode example: https://doc.qt.io/qt-6/qtquick-scenegraph-customrendernode-example.html
- Qt model thread safety: https://doc.qt.io/qt-6.12/qabstractitemmodel.html
- OCCT visualization and selection BVH: https://www.occt3d.com/dev/doc/overview/html/occt_user_guides__visualization.html
