-- Matushell colorscheme, built from matugen's nvim.json, reloaded on wallpaper change

local scheme_path = vim.fn.expand("~/.cache/matugen/nvim.json")
local scheme_dir = vim.fn.fnamemodify(scheme_path, ":h")
local uv = vim.uv or vim.loop

-- blend() indexes these, so reject the scheme rather than half applying it
local required = {
    "surface",
    "surface_container",
    "surface_container_low",
    "surface_container_high",
    "surface_container_highest",
    "on_surface",
    "on_surface_variant",
    "outline",
    "outline_variant",
    "primary",
    "on_primary",
    "primary_container",
    "on_primary_container",
    "tertiary",
    "on_tertiary",
    "tertiary_container",
    "on_tertiary_container",
    "error",
    "term1",
    "term2",
    "term3",
    "term4",
    "term5",
    "term6",
}

local function read_scheme()
    local f = io.open(scheme_path, "r")
    if not f then
        return nil
    end
    local raw = f:read("*a")
    f:close()
    local ok, data = pcall(vim.json.decode, raw)
    if not ok or type(data) ~= "table" or type(data.colors) ~= "table" then
        return nil
    end

    local mode = vim.o.background or "dark"
    local mat_colors = data.colors[mode]
    if not mat_colors then
        return nil
    end

    local out = {}
    for k, v in pairs(mat_colors) do
        -- Matugen outputs hashes natively, just verify format
        if type(v) == "string" and v:match("^#%x%x%x%x%x%x$") then
            out[k] = v
        end
    end

    -- Map Matugen's readable semantic colors to syntax groups instead of base16.
    -- Material You uses a 3-color accent palette, so we distribute them to look cohesive.
    out.term1 = mat_colors.error     -- Errors, Macros, Deletions
    out.term2 = mat_colors.primary   -- Strings, Additions
    out.term3 = mat_colors.tertiary  -- Numbers, Types
    out.term4 = mat_colors.secondary -- Functions

    -- We reuse the 3 core accents for the remaining syntax elements
    -- to maintain a clean, cohesive Material UI look.
    out.term5 = mat_colors.primary   -- Keywords, Statements
    out.term6 = mat_colors.secondary -- Operators, Delimiters

    for _, k in ipairs(required) do
        if not out[k] then
            return nil
        end
    end
    return out, mode
end

local function blend(c1, c2, a)
    local function rgb(h)
        return tonumber(h:sub(2, 3), 16), tonumber(h:sub(4, 5), 16), tonumber(h:sub(6, 7), 16)
    end
    local r1, g1, b1 = rgb(c1)
    local r2, g2, b2 = rgb(c2)
    return string.format(
        "#%02x%02x%02x",
        math.floor(r1 * a + r2 * (1 - a)),
        math.floor(g1 * a + g2 * (1 - a)),
        math.floor(b1 * a + b2 * (1 - a))
    )
end

local function apply(p, mode)
    if not p then
        return
    end

    -- Clear first, else groups set below leak in from the previous colorscheme.
    vim.cmd("highlight clear")
    if vim.fn.exists("syntax_on") == 1 then
        vim.cmd("syntax reset")
    end
    vim.o.background = mode or "dark"
    vim.g.colors_name = "matushell"

    local transparent = vim.g.matushell_transparent ~= false
    local bg = transparent and "NONE" or p.surface
    local container_bg = transparent and "NONE" or p.surface_container
    local container_low_bg = transparent and "NONE" or p.surface_container_low
    local hl = function(g, s)
        vim.api.nvim_set_hl(0, g, s)
    end

    -- Editor UI
    hl("Normal", { fg = p.on_surface, bg = bg })
    hl("NormalNC", { fg = p.on_surface, bg = bg })
    hl("NormalFloat", { fg = p.on_surface, bg = container_bg })
    hl("FloatBorder", { fg = p.outline, bg = "NONE" })
    hl("FloatTitle", { fg = p.primary, bold = true })
    hl("CursorLine", { bg = p.surface_container_high })
    hl("CursorLineNr", { fg = p.primary, bold = true })
    hl("LineNr", { fg = p.outline })
    hl("SignColumn", { bg = bg })
    hl("WinSeparator", { fg = p.outline_variant })
    hl("VertSplit", { fg = p.outline_variant })
    hl("MatchParen", { fg = p.primary, bold = true, underline = true })
    hl("NonText", { fg = p.outline })
    hl("Whitespace", { fg = p.outline_variant })
    hl("ColorColumn", { bg = p.surface_container })
    hl("Folded", { fg = p.on_surface_variant, bg = p.surface_container })
    hl("Conceal", { fg = p.on_surface_variant })

    -- Selection / search
    hl("Visual", { fg = p.on_primary_container, bg = p.primary_container })
    hl("VisualNOS", { fg = p.on_primary_container, bg = p.primary_container })
    hl("Search", { fg = p.on_tertiary_container, bg = p.tertiary_container })
    hl("IncSearch", { fg = p.on_primary, bg = p.primary })
    hl("CurSearch", { fg = p.on_primary, bg = p.primary })

    -- Completion menu
    hl("Pmenu", { fg = p.on_surface, bg = p.surface_container_high })
    hl("PmenuSel", { fg = p.on_primary_container, bg = p.primary_container, bold = true })
    hl("PmenuSbar", { bg = p.surface_container_highest })
    hl("PmenuThumb", { bg = p.outline })

    -- Statusline / tabline
    hl("StatusLine", { fg = p.on_surface, bg = container_bg })
    hl("StatusLineNC", { fg = p.on_surface_variant, bg = container_low_bg })
    hl("TabLineSel", { fg = p.primary, bg = bg, bold = true })
    hl("WinBar", { fg = p.on_surface_variant, bg = bg })

    -- Spell
    hl("SpellBad", { sp = p.error, undercurl = true })
    hl("SpellCap", { sp = p.term3, undercurl = true })
    hl("SpellRare", { sp = p.term5, undercurl = true })
    hl("SpellLocal", { sp = p.term6, undercurl = true })

    -- Diff
    hl("DiffAdd", { bg = blend(p.term2, p.surface, 0.25) })
    hl("DiffChange", { bg = blend(p.term3, p.surface, 0.20) })
    hl("DiffDelete", { bg = blend(p.term1, p.surface, 0.25) })
    hl("DiffText", { bg = blend(p.term3, p.surface, 0.45) })

    -- Syntax
    hl("Comment", { fg = p.on_surface_variant, italic = true })
    hl("String", { fg = p.term2 })
    hl("Number", { fg = p.term3 })
    hl("Boolean", { fg = p.term3 })
    hl("Constant", { fg = p.term3 })
    hl("Function", { fg = p.term4 })
    hl("Statement", { fg = p.term5 })
    hl("Operator", { fg = p.term6 })
    hl("Type", { fg = p.term3 })
    hl("PreProc", { fg = p.term1 })
    hl("Special", { fg = p.term6 })
    hl("Delimiter", { fg = p.on_surface_variant })
    hl("Error", { fg = p.error })
    hl("Todo", { fg = p.on_tertiary, bg = p.tertiary, bold = true })
    hl("Title", { fg = p.primary, bold = true })
    hl("Identifier", { fg = p.on_surface })

    -- Treesitter
    hl("@variable", { fg = p.on_surface })
    hl("@variable.builtin", { fg = p.term5 })
    hl("@variable.parameter", { fg = p.on_surface })
    hl("@variable.member", { fg = p.on_surface })
    hl("@property", { fg = p.on_surface })
    hl("@function", { fg = p.term4 })
    hl("@function.builtin", { fg = p.term5 })
    hl("@function.macro", { fg = p.term1 })
    hl("@constructor", { fg = p.term3 })
    hl("@keyword", { fg = p.term5 })
    hl("@keyword.return", { fg = p.term5, bold = true })
    hl("@string.escape", { fg = p.term6 })
    hl("@type.builtin", { fg = p.term3, italic = true })
    hl("@tag", { fg = p.term4 })
    hl("@tag.attribute", { fg = p.on_surface })
    hl("@namespace", { fg = p.term3 })
    hl("@punctuation.bracket", { fg = p.on_surface_variant })
    hl("@markup.heading", { fg = p.primary, bold = true })
    hl("@markup.link", { fg = p.term4, underline = true })
    hl("@diff.plus", { fg = p.term2 })
    hl("@diff.minus", { fg = p.term1 })

    -- LSP semantic tokens
    hl("@lsp.type.namespace", { link = "@namespace" })
    hl("@lsp.type.type", { link = "@type" })
    hl("@lsp.type.class", { link = "@type" })
    hl("@lsp.type.parameter", { link = "@variable.parameter" })
    hl("@lsp.type.property", { link = "@property" })
    hl("@lsp.type.enumMember", { link = "@number" })
    hl("@lsp.type.function", { link = "@function" })
    hl("@lsp.type.method", { link = "@function" })
    hl("@lsp.type.macro", { link = "@function.macro" })
    hl("@lsp.typemod.variable.readonly", { fg = p.term3 })

    -- Diagnostics
    hl("DiagnosticError", { fg = p.error })
    hl("DiagnosticWarn", { fg = p.term3 })
    hl("DiagnosticInfo", { fg = p.term4 })
    hl("DiagnosticHint", { fg = p.term6 })
    hl("DiagnosticOk", { fg = p.term2 })
    hl("DiagnosticUnderlineError", { sp = p.error, undercurl = true })
    hl("DiagnosticUnderlineWarn", { sp = p.term3, undercurl = true })
    hl("DiagnosticUnderlineInfo", { sp = p.term4, undercurl = true })
    hl("DiagnosticUnderlineHint", { sp = p.term6, undercurl = true })
    hl("DiagnosticUnderlineOk", { sp = p.term2, undercurl = true })
    hl("DiagnosticVirtualTextError", { fg = p.error, bg = blend(p.error, p.surface, 0.15) })
    hl("DiagnosticVirtualTextWarn", { fg = p.term3, bg = blend(p.term3, p.surface, 0.15) })
    hl("DiagnosticVirtualTextInfo", { fg = p.term4, bg = blend(p.term4, p.surface, 0.15) })
    hl("DiagnosticVirtualTextHint", { fg = p.term6, bg = blend(p.term6, p.surface, 0.15) })
    hl("DiagnosticVirtualTextOk", { fg = p.term2, bg = blend(p.term2, p.surface, 0.15) })

    -- Common plugin groups
    for _, g in ipairs({
        "NeoTreeNormal",
        "NeoTreeNormalNC",
        "NeoTreeEndOfBuffer",
        "TelescopeNormal",
        "TelescopePromptNormal",
        "TelescopeResultsNormal",
        "TelescopePreviewNormal",
        "LazyNormal",
        "MasonNormal",
        "WhichKeyFloat",
        "WhichKeyNormal",
        "SnacksDashboardNormal",
        "SnacksPickerNormal",
    }) do
        hl(g, { bg = container_bg })
    end

    for _, g in ipairs({
        "TelescopeBorder",
        "TelescopePromptBorder",
        "TelescopeResultsBorder",
        "TelescopePreviewBorder",
        "NeoTreeFloatBorder",
        "SnacksPickerBorder",
    }) do
        hl(g, { fg = p.outline, bg = "NONE" })
    end

    hl("TelescopeSelection", { bg = p.surface_container_high, bold = true })
    hl("TelescopeMatching", { fg = p.primary, bold = true })
    hl("TelescopePromptPrefix", { fg = p.primary })

    -- Directory
    hl("Directory", { fg = p.term4 })
    hl("NeoTreeDirectoryName", { fg = p.term4 })
    hl("NeoTreeDirectoryIcon", { fg = p.term4 })
    hl("NeoTreeFileName", { fg = p.on_surface })
    hl("NeoTreeFileNameOpened", { fg = p.primary, bold = true })
    hl("NeoTreeRootName", { fg = p.primary, bold = true, italic = true })
    hl("NeoTreeSymbolicLinkTarget", { fg = p.term6 })
    hl("NeoTreeDotfile", { fg = p.outline })
    hl("NeoTreeHiddenByName", { fg = p.outline })
    hl("NeoTreeIndentMarker", { fg = p.outline_variant })
    hl("NeoTreeExpander", { fg = p.outline })
    hl("NeoTreeModified", { fg = p.term3 })
    hl("NeoTreeGitModified", { fg = p.term3 })
    hl("NeoTreeGitAdded", { fg = p.term2 })
    hl("NeoTreeGitDeleted", { fg = p.term1 })
    hl("NeoTreeGitUntracked", { fg = p.term2, italic = true })
    hl("NeoTreeGitIgnored", { fg = p.outline })
    hl("NeoTreeGitConflict", { fg = p.error, bold = true })
    hl("NeoTreeGitStaged", { fg = p.term2 })
    hl("NeoTreeGitUnstaged", { fg = p.term1 })
    hl("GitSignsAdd", { fg = p.term2 })
    hl("GitSignsChange", { fg = p.term3 })
    hl("GitSignsDelete", { fg = p.term1 })

    -- mini.icons
    hl("MiniIconsAzure", { fg = p.term4 })
    hl("MiniIconsBlue", { fg = p.term4 })
    hl("MiniIconsCyan", { fg = p.term6 })
    hl("MiniIconsGreen", { fg = p.term2 })
    hl("MiniIconsGrey", { fg = p.on_surface_variant })
    hl("MiniIconsOrange", { fg = p.term1 })
    hl("MiniIconsPurple", { fg = p.term5 })
    hl("MiniIconsRed", { fg = p.error })
    hl("MiniIconsYellow", { fg = p.term3 })
end

local verify_timer

local function read_apply()
    if vim.g.colors_name ~= "matushell" then
        return true
    end
    local p, mode = read_scheme()
    if not p then
        return false
    end
    apply(p, mode)
    pcall(vim.api.nvim_exec_autocmds, "ColorScheme", { pattern = "matushell", modeline = false })
    return true
end

local function trigger()
    pcall(read_apply)
    if verify_timer and not verify_timer:is_closing() then
        verify_timer:stop()
        verify_timer:close()
    end
    local timer = uv.new_timer()
    verify_timer = timer
    timer:start(
        250,
        0,
        vim.schedule_wrap(function()
            if not timer:is_closing() then
                timer:close()
            end
            if verify_timer == timer then
                verify_timer = nil
            end
            pcall(read_apply)
        end)
    )
end

local function watch()
    if vim.g.matushell_watching then
        return
    end
    local handle = uv.new_fs_event()
    if not handle then
        return
    end
    local ok = handle:start(
        scheme_dir,
        {},
        vim.schedule_wrap(function(err, filename)
            if err then
                return
            end
            if filename == nil or filename == "nvim.json" then
                trigger()
            end
        end)
    )
    if not ok then
        handle:close()
        return
    end
    vim.g.matushell_watching = true
end

local palette, scheme_mode = read_scheme()
if palette then
    apply(palette, scheme_mode)
else
    vim.cmd("highlight clear")
    if vim.fn.exists("syntax_on") == 1 then
        vim.cmd("syntax reset")
    end
    vim.g.colors_name = "matushell"
end
watch()
