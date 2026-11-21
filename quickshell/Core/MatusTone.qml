pragma Singleton
pragma ComponentBehavior: Bound

import QtQuick
import qs.Core

// MatusTone — Centralized tonal token facade and ambient tone resolver.
// Part of qs.Core; provides standardized M3 tonal schema, ambient synchronization,
// and canonical Theming fallbacks.
Item {
    id: root

    // --- Public API ---
    // Ambient tone active in the current surface context (e.g. Settings Hub chapter view).
    // When null, all tone-aware components automatically fall back to defaultTone.
    property var activeTone: null

    // Standardized shell fallback tone mapping 1:1 to canonical Theming roles
    readonly property var defaultTone: ({
            bg: Theming.surfaceContainerLow,
            cont: Theming.primaryContainer,
            on: Theming.surfaceOn,
            onVariant: Theming.surfaceVariantOn,
            acc: Theming.primary,
            accOn: Theming.primaryOn,
            row: Theming.withAlpha(Theming.surfaceContainer, MatusConfig.appearance.layerTransparency),
            well: Theming.surfaceContainerLowest,
            surfaceCont: Theming.surfaceContainer,
            surfaceContLow: Theming.surfaceContainerLow,
            surfaceContHigh: Theming.surfaceContainerHigh,
            surfaceContHighest: Theming.secondaryContainer,
            surfaceContLowest: Theming.surfaceContainerLowest,
            pill: Theming.secondaryContainer,
            pillOn: Theming.secondaryContainerOn,
            border: Theming.withAlpha(Theming.outlineVariant, 0.5)
        })

    // --- Functions ---
    // Safely resolves a tone: explicit override > ambient activeTone > defaultTone
    function resolve(explicitTone) {
        if (explicitTone !== null && explicitTone !== undefined)
            return explicitTone
        if (root.activeTone !== null && root.activeTone !== undefined)
            return root.activeTone
        return root.defaultTone
    }

    // Builder helper for creating a standardized tone object with safe defaults
    function createTone(spec) {
        if (!spec)
            return root.defaultTone

        var isDark = Theming.isDark
        var baseAcc = spec.acc ?? Theming.primary
        var baseAccOn = spec.accOn ?? Theming.primaryOn
        var baseBg = spec.bg ?? spec.cont ?? Theming.surfaceContainerLow
        var baseOn = spec.on ?? Theming.surfaceOn

        return {
            bg: baseBg,
            cont: baseBg,
            on: baseOn,
            onVariant: spec.onVariant ?? Theming.surfaceVariantOn,
            acc: baseAcc,
            accOn: baseAccOn,
            surfaceCont: spec.surfaceCont ?? Theming.surfaceContainer,
            surfaceContLow: spec.surfaceContLow ?? Theming.surfaceContainerLow,
            surfaceContHigh: spec.surfaceContHigh ?? Theming.surfaceContainerHigh,
            surfaceContHighest: spec.surfaceContHighest ?? spec.pill ?? Theming.secondaryContainer,
            surfaceContLowest: spec.surfaceContLowest ?? spec.well ?? Theming.surfaceContainerLowest,
            row: spec.row ?? spec.surfaceContLow ?? Theming.surfaceContainer,
            well: spec.well ?? spec.surfaceContLowest ?? Theming.surfaceContainerLowest,
            frame: spec.frame ?? spec.well ?? Theming.surfaceContainerLowest,
            pill: spec.pill ?? spec.surfaceContHighest ?? Theming.secondaryContainer,
            pillOn: spec.pillOn ?? baseOn,
            border: spec.border ?? Theming.withAlpha(Theming.outlineVariant, 0.5),
            hueType: spec.hueType ?? "primary",
            variant: spec.variant ?? 0
        }
    }
}
