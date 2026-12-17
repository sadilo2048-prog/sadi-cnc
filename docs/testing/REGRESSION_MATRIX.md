# Sadi CNC Professional — Regression and Device Test Matrix

This is the minimum acceptance matrix for the rebuild. A test is not considered passed because the APK compiled; device tests require an actual install and user/device result.

## Fixture set
| Fixture | Purpose | Required recorded outputs |
|---|---|---|
| Simple block with one through-hole | Import and topology baseline | file read, solids, faces, edges, triangles, dimensions |
| Moderate complexity bracket (the supplied 96-edge test STEP) | Touch selection and scrolling | topology counts, model load time, picker open time, scroll latency |
| Dense curved part | Curves, tessellation, edge picking | faces, edges, tessellation points, frame-time, pick latency |
| Large/high-triangle part | Stress and memory | triangles, peak memory, import duration, sustained frame-time |
| Invalid/truncated STEP | Error and recovery | stable error message, no partial/corrupt active model |
| STEP with multiple roots/solids | Transfer and project behavior | root count, solid count, dimensions and topology mapping |

## Functional regression
- Import a valid STEP and verify the model, dimensions, face count and edge count.
- Clear model and import another model; no old selection or result may survive.
- Open an existing project and reload its model after app restart.
- Select a visible front edge; verify edge index and metadata.
- Attempt to select a hidden back-side edge; it must not win over the visible surface.
- Select a face; verify face type, area and center.
- Measure edge-edge, face-face and edge-face distances against known CAD truth values.
- Measure circle radius/diameter from a circular edge and cylindrical face.
- Select 2, 3 and 12 edges; verify pair counts 1, 3 and 66 and stable results.
- Close picker without calculating; no geometry operation should start.
- Rename project, save setup and tools, force-close/reopen, verify persisted values.
- Export project backup, remove/clear local test copy, restore backup, verify model and metadata.
- Invalid import must not replace the previously valid project model or lose the original STEP file.

## Scroll / touch performance
Record on the same device, screen resolution and app build:
- Cold and warm picker open time.
- First visible row time and total model population time.
- Time for one 100–200 px drag.
- Time to complete a 3-screen flick and settle.
- Number of dropped frames / frame-time p50, p95 and max during scroll.
- Tap response time and selected-row visual update time.
- Repeat with 96, 180, 500, 2,000 and 10,000 synthetic rows to separate ListView behavior from geometry size.
- Repeat while viewport is visible and while viewport is hidden.
- Verify zero geometry calls, mesh rebuilds, STEP operations and full model resets during scroll/tap.

## Viewport performance and correctness
- Record frame-time p50/p95/max for rotate, pinch, zoom, pan and idle.
- Test the same model at default, 2x and maximum supported zoom.
- Verify camera transform and orientation parity after app reopen.
- Verify edge highlighting, edge numbers, selected face and axes.
- Compare the current renderer with candidate renderers using identical camera states and mesh buffers.
- Capture memory after import, after 5 minutes rotating, after repeated model swaps and after closing dialogs.

## Concurrency and lifecycle
- Start import then cancel; no stale geometry may appear.
- Start import A then request import B; A's late result must not overwrite B.
- Close/clear project while worker tasks are pending; no use-after-free or stale UI update.
- Repeatedly open/close selection and measurement panels; no accumulating timers, connections or delegates.
- Worker errors must be delivered to GUI safely and must not freeze the UI.
- QAbstractItemModel row changes must occur on its owning thread.

## CAM validation (future, independent gate)
- Verify machine identity from physical nameplate and exact Siemens control software/options.
- Confirm axis configuration, travel limits, work offsets, tool table semantics, tool-change behavior, spindle limits, feed modes, units and safe start/end blocks.
- Golden tests for each operation and post output.
- Backplot every program; compare toolpath and stock-removal result.
- Simulate limits, collisions and retracts.
- Prove out on a safe test setup under qualified operator supervision before any production use.

## Required CI artifacts
- APK + build commit SHA + dependency versions.
- Test fixture metadata and import/mesh counts.
- Unit-test output and crash logs.
- Benchmark CSV for import, picking, scroll, measurement and rendering.
- Screenshots or short screen recordings for visual regression.
- SHA256 checksums for APK and fixture files.
