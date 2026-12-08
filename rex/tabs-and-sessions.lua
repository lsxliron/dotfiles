-- Tabs management
rex.bind("ctrl+s>c", "client.tab.new")
rex.bind("ctrl+s>shift+7", "client.tab.close")

-- Cycle through the tabs (windows) of the *current* session only, wrapping
-- at either end. The current tab is the one holding the pane the key was
-- pressed in, which is what the app is showing.
rex.action({
	name = "session_tab_cycle",
	title = "Cycle Tabs in Current Session",
	repeats = true,
	run = function(ctx, args)
		local step = (args and args.direction == "previous") and -1 or 1
		if not ctx.session_id or ctx.session_id == "" then
			return
		end
		local view, err = rex.session.view({ session_id = ctx.session_id })
		if not view or err then
			return
		end
		local windows = view.windows or {}
		if #windows < 2 then
			return
		end

		local current_id = view.active_window_id
		if ctx.block_id and ctx.block_id ~= "" then
			local info = rex.session.describe_block({ session_id = ctx.session_id, block_id = ctx.block_id })
			if info and info.block and info.block.window_id then
				current_id = info.block.window_id
			end
		end

		local current = 1
		for i, w in ipairs(windows) do
			if w.window_id == current_id then
				current = i
				break
			end
		end

		local target = windows[((current - 1 + step) % #windows) + 1]
		rex.client.queue("session.select", { session_id = ctx.session_id, window_id = target.window_id })
	end,
})

-- move between tabs (current session only)
rex.bind("ctrl+s>n", "session_tab_cycle", { direction = "next" })
rex.bind("ctrl+s>p", "session_tab_cycle", { direction = "previous" })

-- Go to the Nth tab (window) of the *current* session.
-- client.tab.goto counts tabs across every session, so we resolve the index
-- against this session's own window list instead.
rex.action({
	name = "session_tab_goto",
	title = "Go to Tab in Current Session",
	run = function(ctx, args)
		local index = args and tonumber(args.index)
		if not index or not ctx.session_id or ctx.session_id == "" then
			return
		end
		local view, err = rex.session.view({ session_id = ctx.session_id })
		if not view or err then
			return
		end
		local window = (view.windows or {})[index]
		if window then
			-- Ask the app to show the tab; it doesn't follow the server's active window.
			rex.client.queue("session.select", { session_id = ctx.session_id, window_id = window.window_id })
		end
	end,
})

-- Assign indexes to tabs 1-9 (scoped to the current session)
for i = 1, 9 do
	rex.bind("ctrl+s>" .. i, "session_tab_goto", { index = i })
end

rex.bind("ctrl+s>t", "client.tab.rename")

-- Session management
rex.bind("ctrl+s>o", "session.rename")
rex.bind("ctrl+s>shift+x", "session.close")
