-- Directional focus that can reach floating panes.
--
-- Rex's session.focus_direction only picks blocks that lie entirely in the
-- requested direction, so a float overlapping the layout is never chosen, and
-- once inside a float no direction leads out. When a window has a visible
-- float, this compares block centres instead: a centred float sits "between"
-- the panes on either side of it. Windows without floats keep Rex's own behavior.
--
-- rex-navigator calls rex.session.focus_direction, so replacing it here covers
-- its Ctrl-h/j/k/l actions. Neovim's edge handoff calls the smart_focus action
-- below (see nvim/lua/plugins/rex-navigator.lua).

local native = rex.session.focus_direction

local axes = {
	left = { 1, -1 },
	right = { 1, 1 },
	up = { 2, -1 },
	down = { 2, 1 },
}

local function collect(node, layer, index, out)
	if not node then
		return
	end
	if node.block_id then
		local r = node.rect
		out[#out + 1] = {
			id = node.block_id,
			center = { r[1] + r[3] / 2, r[2] + r[4] / 2 },
			floating = layer.kind ~= "tiled",
			order = index,
		}
	elseif node.split then
		collect(node.split.before, layer, index, out)
		collect(node.split.after, layer, index, out)
	end
end

local function smart_focus(args)
	local view = rex.session.view({ session_id = args.session_id })
	if not view or not view.active_window_id then
		return native(args)
	end
	local window
	for _, w in ipairs(view.windows or {}) do
		if w.window_id == view.active_window_id then
			window = w
		end
	end
	if not window then
		return native(args)
	end

	local blocks, has_float, current = {}, false, nil
	for index, layer in ipairs(window.layers or {}) do
		if layer.state ~= "minimized" then
			collect(layer.layout, layer, index, blocks)
		end
	end
	for _, b in ipairs(blocks) do
		has_float = has_float or b.floating
		if b.id == window.focused_block_id then
			current = b
		end
	end
	if not has_float or not current then
		return native(args)
	end

	local dir = axes[args.direction]
	if not dir then
		return native(args)
	end
	local axis, sign = dir[1], dir[2]
	local other = axis == 1 and 2 or 1

	local best, best_score
	for _, b in ipairs(blocks) do
		if b.id ~= current.id then
			local primary = (b.center[axis] - current.center[axis]) * sign
			if primary > 1e-6 then
				-- Prefer blocks straight ahead; break ties with the frontmost layer.
				local score = primary + 2 * math.abs(b.center[other] - current.center[other])
				if not best or score < best_score - 1e-9 or (math.abs(score - best_score) <= 1e-9 and b.order > best.order) then
					best, best_score = b, score
				end
			end
		end
	end

	if best then
		return rex.session.focus_block({ session_id = view.session_id, block_id = best.id })
	end
	-- At an edge: wrap like Rex does for tiled panes; a float just stays put.
	if args.wrap and not current.floating then
		return native(args)
	end
	return {}
end

rex.session.focus_direction = smart_focus

-- For Neovim's edge handoff: `rex do -b <block> smart_focus direction=left wrap=false`.
-- Only moves focus if the calling pane still has it.
rex.action({
	name = "smart_focus",
	title = "Focus Direction (including floating panes)",
	run = function(ctx, args)
		args = args or {}
		local view = rex.session.view({ session_id = ctx.session_id })
		for _, w in ipairs((view and view.windows) or {}) do
			if w.window_id == view.active_window_id and w.focused_block_id ~= ctx.block_id then
				return
			end
		end
		smart_focus({
			session_id = ctx.session_id,
			direction = args.direction,
			wrap = args.wrap == true or args.wrap == "true",
		})
	end,
})
