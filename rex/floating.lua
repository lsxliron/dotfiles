-- Floating panes that run a command, like tmux's `display-popup`.

-- Directory of the focused pane's foreground program, so the popup opens where you are.
local function pane_cwd(ctx)
	local proc = rex.block.call("com.superlogical.terminal", "process", {
		session_id = ctx.session_id,
		block_id = ctx.block_id,
	})
	local fg = proc and proc.foreground
	return fg and fg.cwd or nil
end

-- Quotes one word for the shell, so it can be typed in as input.
local function shell_quote(word)
	if word:match("^[%w%-%._/=:@%%+,]+$") then
		return word
	end
	return "'" .. word:gsub("'", "'\\''") .. "'"
end

-- Opens a floating pane in the current window.
--   args.command:       program and arguments, e.g. { "lazygit" }; omit for a plain shell
--   args.close_on_exit: true (default) closes the pane when the program quits;
--                       false runs it inside a shell, so you're left at a prompt afterwards
--   args.input:         extra text to type into the shell once it starts (end with "\r" to run it)
--   args.label:         pane title
--   args.bounds:        { x, y, w, h } as fractions of the window (default: centered, 80%)
rex.action({
	name = "float_command",
	title = "Open Command in Floating Pane",
	run = function(ctx, args)
		args = args or {}
		local options = { cwd = pane_cwd(ctx) }
		if args.command and args.close_on_exit ~= false then
			-- The program is the pane's process, so the pane closes when it exits.
			options.command = args.command
			-- Read ~/.zshrc so the command sees the same PATH/env as your prompt.
			options.interactive = true
		elseif args.command then
			-- Start a shell and type the command, so the shell remains after it exits.
			local words = {}
			for i, word in ipairs(args.command) do
				words[i] = shell_quote(word)
			end
			options.initial_input = table.concat(words, " ") .. "\r"
		end
		if args.input then
			options.initial_input = (options.initial_input or "") .. args.input
		end
		local _, err = rex.session.new_layer({
			session_id = ctx.session_id,
			bounds = args.bounds or { 0.1, 0.1, 0.8, 0.8 },
			focus = true,
			layout = {
				block = {
					flavor = "com.superlogical.terminal.shell",
					label = args.label or "float",
					options = options,
				},
			},
		})
		if err then
			error(err, 0)
		end
	end,
})

-- worktrunk: keep the shell, so you land in the chosen worktree
-- (needs wt's shell integration: `wt config shell install`).
rex.bind("ctrl+s>w", "float_command", { label = "worktrunk", command = { "wt", "switch" }, close_on_exit = false })

-- lazygit: the pane closes when lazygit quits.
rex.bind("ctrl+s>g", "float_command", { label = "lazygit", command = { "lazygit" }, close_on_exit = true })
