# Sadi CNC Diagnostic Lab

Independent browser-based diagnostic report analyzer for Sadi CNC.

## Scope
- Accepts JSON diagnostic reports pasted into the page or selected as a file.
- Summarizes frame timing, contentY movement, event-loop pauses, and list metrics.
- Applies transparent heuristic checks; it does not claim to identify a root cause from incomplete telemetry.
- All analysis runs locally in the browser. No report upload or backend is used.

## Deploy
This directory is intended to be the Vercel project root. It is a static site; no build step or environment variables are required.

## Safety boundary
This tool does not modify the Android app, build APKs, or connect to CNC machinery.
