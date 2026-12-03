<!--
Agent Navigation Card:
- Domain: Shared QML motion vocabulary
- Primary Code Locations: quickshell/Components/Animations/MatusJellySurface.qml, quickshell/Components/Animations/BlobJelly.js
- Key Symbols: MatusJellySurface, MatusJelly, BlobJelly
- Related Docs: ui/motion-and-shapes.md
-->

# Glossary

## Jelly close surface

A `MatusJellySurface` owns the spring state for one deforming shell surface. Its interface exposes the gated `stretch`, `dentStretch`, spring `active` state, optional frame-band `dent`, and `matrixFor()` / `rectFor()` projections. A surface supplies its motion source, optional separate dent-spring tuning, and dent geometry; it keeps surface-specific gating at those inputs. Shared motion formulas live in `quickshell/Components/Animations/BlobJelly.js`; shape descriptors remain in `Modules/UnifiedShell/BlobFieldShapes.js`. See [motion-and-shapes.md](ui/motion-and-shapes.md).
