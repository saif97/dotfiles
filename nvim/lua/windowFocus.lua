-- Directional window focus that prefers the most recently used neighbour (like
-- VS Code). Plain <C-w>hjkl picks the neighbour level with the cursor instead.
local M = {}

local leave_count = 0

local function edges(win)
	local row, col = unpack(vim.api.nvim_win_get_position(win))
	return {
		top = row,
		left = col,
		-- +1 skips the separator, so this is where the next window starts
		bottom = row + vim.api.nvim_win_get_height(win) + 1,
		right = col + vim.api.nvim_win_get_width(win) + 1,
	}
end

local function is_neighbour(cur, other, dir)
	local rows_overlap = other.top < cur.bottom and other.bottom > cur.top
	local cols_overlap = other.left < cur.right and other.right > cur.left
	return ({
		h = rows_overlap and other.right == cur.left,
		l = rows_overlap and other.left == cur.right,
		k = cols_overlap and other.bottom == cur.top,
		j = cols_overlap and other.top == cur.bottom,
	})[dir]
end

---@param dir "h"|"j"|"k"|"l"
function M.go(dir)
	-- Floating windows have no neighbours
	if vim.api.nvim_win_get_config(0).relative ~= "" then return vim.cmd.wincmd(dir) end

	local cur = edges(0)
	local best, best_stamp = nil, 0
	for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
		local config = vim.api.nvim_win_get_config(win)
		local stamp = vim.w[win].last_left or 0
		if
			stamp > best_stamp
			and config.relative == ""
			and config.focusable
			and is_neighbour(cur, edges(win), dir)
		then
			best, best_stamp = win, stamp
		end
	end

	if best then
		vim.api.nvim_set_current_win(best)
	else
		-- No neighbour visited yet: use Vim's own choice
		vim.cmd.wincmd(dir)
	end
end

function M.setup()
	vim.api.nvim_create_autocmd("WinLeave", {
		desc = "Record window recency for directional focus",
		group = vim.api.nvim_create_augroup("window-focus-recency", { clear = true }),
		callback = function()
			leave_count = leave_count + 1
			vim.w.last_left = leave_count
		end,
	})
end

return M
