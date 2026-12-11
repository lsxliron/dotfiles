-- Resume Neovim after a Rex server restart.
-- Neovim never reports a resume command itself, so `detect = true` lets Rex
-- record it whenever it runs in a pane's foreground.

-- Plain `nvim`: restart it and restore the cwd's persistence.nvim session.
rex.set("resume.trust.nvim", {
	command = { "nvim" },
	detect = true,
	run = { "nvim", "-c", "lua require('persistence').load()" },
})

-- `nvim <file-or-dir>`: restart with the same argument.
rex.set("resume.trust.nvim_file", {
	command = { "nvim", rex.match.any },
	detect = true,
})
