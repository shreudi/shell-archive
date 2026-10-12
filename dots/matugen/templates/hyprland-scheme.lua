-- Matushell template: emits a Lua color table consumed by the Hyprland Lua config.
-- Mirrors the full token set previously provided by scheme/current.conf so the
-- shell and downstream consumers keep working. Colors are hex without '#'.
return {
    mode = "{{mode}}",

    -- Palette key colors
    primaryPaletteKeyColor         = "{{ palettes.primary._40.hex_stripped }}",
    secondaryPaletteKeyColor       = "{{ palettes.secondary._40.hex_stripped }}",
    tertiaryPaletteKeyColor        = "{{ palettes.tertiary._40.hex_stripped }}",
    neutralPaletteKeyColor         = "{{ palettes.neutral._40.hex_stripped }}",
    neutralVariantPaletteKeyColor  = "{{ palettes.neutral_variant._40.hex_stripped }}",
    errorPaletteKeyColor           = "{{ palettes.error._40.hex_stripped }}",
    primary_paletteKeyColor        = "{{ palettes.primary._40.hex_stripped }}",
    secondary_paletteKeyColor      = "{{ palettes.secondary._40.hex_stripped }}",
    tertiary_paletteKeyColor       = "{{ palettes.tertiary._40.hex_stripped }}",
    neutral_paletteKeyColor        = "{{ palettes.neutral._40.hex_stripped }}",
    neutral_variant_paletteKeyColor = "{{ palettes.neutral_variant._40.hex_stripped }}",

    -- Surface roles
    background            = "{{ colors.background.default.hex_stripped }}",
    onBackground          = "{{ colors.on_background.default.hex_stripped }}",
    surface               = "{{ colors.surface.default.hex_stripped }}",
    surfaceDim            = "{{ colors.surface_dim.default.hex_stripped }}",
    surfaceBright         = "{{ colors.surface_bright.default.hex_stripped }}",
    surfaceContainerLowest = "{{ colors.surface_container_lowest.default.hex_stripped }}",
    surfaceContainerLow   = "{{ colors.surface_container_low.default.hex_stripped }}",
    surfaceContainer      = "{{ colors.surface_container.default.hex_stripped }}",
    surfaceContainerHigh  = "{{ colors.surface_container_high.default.hex_stripped }}",
    surfaceContainerHighest = "{{ colors.surface_container_highest.default.hex_stripped }}",
    onSurface             = "{{ colors.on_surface.default.hex_stripped }}",
    surfaceVariant        = "{{ colors.surface_variant.default.hex_stripped }}",
    onSurfaceVariant      = "{{ colors.on_surface_variant.default.hex_stripped }}",
    inverseSurface        = "{{ colors.inverse_surface.default.hex_stripped }}",
    inverseOnSurface      = "{{ colors.inverse_on_surface.default.hex_stripped }}",
    outline               = "{{ colors.outline.default.hex_stripped }}",
    outlineVariant        = "{{ colors.outline_variant.default.hex_stripped }}",
    shadow                = "{{ colors.shadow.default.hex_stripped }}",
    scrim                 = "{{ colors.scrim.default.hex_stripped }}",
    surfaceTint           = "{{ colors.surface_tint.default.hex_stripped }}",

    -- Primary
    primary        = "{{ colors.primary.default.hex_stripped }}",
    primaryDim     = "{{ colors.primary.default.hex_stripped | lighten: -10.0 }}",
    onPrimary      = "{{ colors.on_primary.default.hex_stripped }}",
    primaryContainer = "{{ colors.primary_container.default.hex_stripped }}",
    onPrimaryContainer = "{{ colors.on_primary_container.default.hex_stripped }}",
    inversePrimary = "{{ colors.inverse_primary.default.hex_stripped }}",
    primaryFixed   = "{{ colors.primary_fixed.default.hex_stripped }}",
    primaryFixedDim = "{{ colors.primary_fixed_dim.default.hex_stripped }}",
    onPrimaryFixed = "{{ colors.on_primary_fixed.default.hex_stripped }}",
    onPrimaryFixedVariant = "{{ colors.on_primary_fixed_variant.default.hex_stripped }}",

    -- Secondary
    secondary        = "{{ colors.secondary.default.hex_stripped }}",
    secondaryDim     = "{{ colors.secondary.default.hex_stripped | lighten: -10.0 }}",
    onSecondary      = "{{ colors.on_secondary.default.hex_stripped }}",
    secondaryContainer = "{{ colors.secondary_container.default.hex_stripped }}",
    onSecondaryContainer = "{{ colors.on_secondary_container.default.hex_stripped }}",
    secondaryFixed   = "{{ colors.secondary_fixed.default.hex_stripped }}",
    secondaryFixedDim = "{{ colors.secondary_fixed_dim.default.hex_stripped }}",
    onSecondaryFixed = "{{ colors.on_secondary_fixed.default.hex_stripped }}",
    onSecondaryFixedVariant = "{{ colors.on_secondary_fixed_variant.default.hex_stripped }}",

    -- Tertiary
    tertiary        = "{{ colors.tertiary.default.hex_stripped }}",
    tertiaryDim     = "{{ colors.tertiary.default.hex_stripped | lighten: -10.0 }}",
    onTertiary      = "{{ colors.on_tertiary.default.hex_stripped }}",
    tertiaryContainer = "{{ colors.tertiary_container.default.hex_stripped }}",
    onTertiaryContainer = "{{ colors.on_tertiary_container.default.hex_stripped }}",
    tertiaryFixed   = "{{ colors.tertiary_fixed.default.hex_stripped }}",
    tertiaryFixedDim = "{{ colors.tertiary_fixed_dim.default.hex_stripped }}",
    onTertiaryFixed = "{{ colors.on_tertiary_fixed.default.hex_stripped }}",
    onTertiaryFixedVariant = "{{ colors.on_tertiary_fixed_variant.default.hex_stripped }}",

    -- Error
    error        = "{{ colors.error.default.hex_stripped }}",
    errorDim     = "{{ colors.error.default.hex_stripped | lighten: -15.0 }}",
    onError      = "{{ colors.on_error.default.hex_stripped }}",
    errorContainer = "{{ colors.error_container.default.hex_stripped }}",
    onErrorContainer = "{{ colors.on_error_container.default.hex_stripped }}",

    -- Terminal 16-color palette
    term0  = "{{ base16.base00.default.hex_stripped }}",
    term1  = "{{ base16.base08.default.hex_stripped }}",
    term2  = "{{ base16.base0b.default.hex_stripped }}",
    term3  = "{{ base16.base0a.default.hex_stripped }}",
    term4  = "{{ base16.base0d.default.hex_stripped }}",
    term5  = "{{ base16.base0e.default.hex_stripped }}",
    term6  = "{{ base16.base0c.default.hex_stripped }}",
    term7  = "{{ base16.base05.default.hex_stripped }}",
    term8  = "{{ base16.base03.default.hex_stripped }}",
    term9  = "{{ base16.base09.default.hex_stripped }}",
    term10 = "{{ base16.base0b.default.hex_stripped | lighten: 15.0 }}",
    term11 = "{{ base16.base0a.default.hex_stripped | lighten: 15.0 }}",
    term12 = "{{ base16.base0d.default.hex_stripped | lighten: 15.0 }}",
    term13 = "{{ base16.base0e.default.hex_stripped | lighten: 15.0 }}",
    term14 = "{{ base16.base0c.default.hex_stripped | lighten: 15.0 }}",
    term15 = "{{ base16.base07.default.hex_stripped }}",

    -- Catppuccin-style names
    rosewater = "{{ colors.on_surface.default.hex_stripped | lighten: 8.0 }}",
    flamingo  = "{{ colors.on_surface_variant.default.hex_stripped | lighten: 18.0 }}",
    pink      = "{{ colors.tertiary.default.hex_stripped | lighten: 10.0 }}",
    mauve     = "{{ colors.tertiary.default.hex_stripped }}",
    red       = "{{ colors.error.default.hex_stripped }}",
    maroon    = "{{ colors.error.default.hex_stripped | lighten: -8.0 }}",
    peach     = "{{ colors.error.default.hex_stripped | lighten: 10.0 }}",
    yellow    = "{{ colors.tertiary.default.hex_stripped | lighten: 20.0 }}",
    green     = "{{ colors.primary.default.hex_stripped | lighten: 8.0 }}",
    teal      = "{{ colors.secondary.default.hex_stripped | lighten: 5.0 }}",
    sky       = "{{ colors.primary.default.hex_stripped | lighten: 12.0 }}",
    sapphire  = "{{ colors.primary.default.hex_stripped | lighten: 3.0 }}",
    blue      = "{{ colors.primary.default.hex_stripped }}",
    lavender  = "{{ colors.tertiary.default.hex_stripped | lighten: 5.0 }}",

    -- Pywal-style names
    text     = "{{ colors.on_surface.default.hex_stripped }}",
    subtext1 = "{{ colors.on_surface_variant.default.hex_stripped }}",
    subtext0 = "{{ colors.outline.default.hex_stripped }}",
    overlay2 = "{{ colors.outline.default.hex_stripped | lighten: -6.0 }}",
    overlay1 = "{{ colors.outline_variant.default.hex_stripped | lighten: 4.0 }}",
    overlay0 = "{{ colors.outline_variant.default.hex_stripped | lighten: -5.0 }}",
    surface2 = "{{ colors.surface_container_high.default.hex_stripped }}",
    surface1 = "{{ colors.surface_container.default.hex_stripped }}",
    surface0 = "{{ colors.surface_container_low.default.hex_stripped }}",
    base     = "{{ colors.surface.default.hex_stripped }}",
    mantle   = "{{ colors.surface_dim.default.hex_stripped }}",
    crust    = "{{ colors.surface_container_lowest.default.hex_stripped }}",

    -- Success role
    <* if {{ is_dark_mode }} *>
    success = "{{ colors.primary.default.hex_stripped | lighten: 15.0 | saturate: -15.0, hsl }}",
    onSuccessContainer = "{{ colors.on_primary_container.default.hex_stripped | lighten: 5.0 }}",
    <* else *>
    success = "{{ colors.primary.default.hex_stripped | saturate: -15.0, hsl }}",
    onSuccessContainer = "{{ colors.on_primary_container.default.hex_stripped }}",
    <* endif *>
    onSuccess = "{{ colors.on_primary.default.hex_stripped }}",
    successContainer = "{{ colors.primary_container.default.hex_stripped }}",

    -- KDE Konsole syntax-highlight colors (Selection variants mirror their base;
    -- table literals cannot self-reference, so the expression is repeated)
    <* if {{ is_dark_mode }} *>
    klink = "{{ colors.primary.default.hex_stripped | lighten: -25.0 | saturate: 30.0, hsl }}",
    klinkSelection = "{{ colors.primary.default.hex_stripped | lighten: -25.0 | saturate: 30.0, hsl }}",
    kvisited = "{{ colors.tertiary.default.hex_stripped | lighten: -20.0 | saturate: 30.0, hsl }}",
    kvisitedSelection = "{{ colors.tertiary.default.hex_stripped | lighten: -20.0 | saturate: 30.0, hsl }}",
    kpositive = "{{ colors.primary.default.hex_stripped | lighten: -20.0 | saturate: 30.0, hsl }}",
    kpositiveSelection = "{{ colors.primary.default.hex_stripped | lighten: -20.0 | saturate: 30.0, hsl }}",
    <* else *>
    klink = "{{ colors.primary.default.hex_stripped | saturate: 30.0, hsl }}",
    klinkSelection = "{{ colors.primary.default.hex_stripped | saturate: 30.0, hsl }}",
    kvisited = "{{ colors.tertiary.default.hex_stripped | saturate: 30.0, hsl }}",
    kvisitedSelection = "{{ colors.tertiary.default.hex_stripped | saturate: 30.0, hsl }}",
    kpositive = "{{ colors.primary.default.hex_stripped | saturate: 30.0, hsl }}",
    kpositiveSelection = "{{ colors.primary.default.hex_stripped | saturate: 30.0, hsl }}",
    <* endif *>
    knegative = "{{ colors.error.default.hex_stripped | set_lightness: 50.0 }}",
    knegativeSelection = "{{ colors.error.default.hex_stripped | set_lightness: 50.0 }}",
    kneutral = "{{ colors.secondary.default.hex_stripped | set_lightness: 55.0 }}",
    kneutralSelection = "{{ colors.secondary.default.hex_stripped | set_lightness: 55.0 }}",
}
