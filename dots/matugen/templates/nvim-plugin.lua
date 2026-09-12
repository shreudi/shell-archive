-- Applies the matugen colorscheme under lazy.nvim.
-- Not using lazy.nvim? Put colors/matugen.lua on your runtimepath and call
-- vim.cmd.colorscheme("matugen") yourself.
--
-- vim.g.matugen_transparent = false  -- opaque background, default true

-- VimEnter so plugins shipping highlight groups have loaded first
vim.api.nvim_create_autocmd("VimEnter", {
	once = true,
	group = vim.api.nvim_create_augroup("matugen_colorscheme", { clear = true }),
	callback = function()
		pcall(vim.cmd.colorscheme, "matugen")
	end,
})

-- optional = true so this only applies if LazyVim is already installed
return {
	{ "LazyVim/LazyVim", optional = true, opts = { colorscheme = "matugen" } },
}
