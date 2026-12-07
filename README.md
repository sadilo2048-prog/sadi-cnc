# Sadi CNC Professional

**Android-first CNC CAD/CAM project.** The primary product target is an Android APK, with a touch-first interface and a native C++ core.

## Current milestone: Android shell

This first repository milestone establishes:
- Qt 6 / C++ / QML application structure.
- A touch-friendly graphite-and-gold interface shell.
- Android arm64 build workflow using GitHub Actions.
- A clear boundary between the UI shell and future CAD/CAM modules.

This is a foundation, **not yet a CAD/CAM application**. STEP import, OCCT geometry, CAM, simulation, and machine-specific post-processors will be added only after the Android build pipeline is proven.

## Build

Push to `main` or run **Actions → Android APK → Run workflow**. The workflow installs Qt and Android build dependencies, builds the Android arm64 APK, and uploads the generated APK as a workflow artifact if packaging succeeds.

## Planned technical layers

- UI: Qt Quick / QML
- Native core: C++ (modular)
- Geometry: Open CASCADE Technology (OCCT), after Android compatibility and licensing validation
- CAM and simulation: separate modules with automated tests
- Post processor: machine/controller-specific and gated by validation

## Safety

No executable G-code is generated in this milestone. Any future post processor must be validated for the exact machine, controller software, kinematics, tools, fixtures, and work offsets. Simulation does not replace a controlled dry run and operator approval.

## Device reference

Initial machine reference: FP4ME vertical milling machine, reported Siemens SINUMERIK 808D. The exact controller variant/software and machine configuration still require confirmation from the machine itself. No machine-specific G-code is authorized by this information alone.
