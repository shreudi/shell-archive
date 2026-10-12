-- Applies the matushell colorscheme under lazy.nvim.
-- Not using lazy.nvim? Put colors/matushell.lua on your runtimepath and call
-- vim.cmd.colorscheme("matushell") yourself.
--
-- vim.g.matushell_transparent = false  -- opaque background, default true

-- VimEnter so plugins shipping highlight groups have loaded first
vim.api.nvim_create_autocmd("VimEnter", {
	once = true,
	group = vim.api.nvim_create_augroup("matushell_colorscheme", { clear = true }),
	callback = function()
		pcall(vim.cmd.colorscheme, "matushell")
	end,
})

-- optional = true so this only applies if LazyVim is already installed
return {
	{ "LazyVim/LazyVim", optional = true, opts = { colorscheme = "matushell" } },
}
