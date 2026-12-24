local M = {}

-- Toggle checkbox, keeping done items on top: ticked items move (with their children) to the
-- top of their list, unticked ones move just below the done items that follow
function M.toggle()
	-- ✓ is the last marker in vim.g.bullets_checkbox_markers (keymaps.lua)
	local function is_done(l)
		return vim.fn.getline(l):match("^%s*[-*+] %[✓%]") ~= nil
	end
	local row = vim.fn.line(".")
	local was_done = is_done(row)
	vim.cmd("ToggleCheckbox")
	if is_done(row) == was_done then return end

	local indent = vim.fn.indent(row)
	local function in_list(l)
		return vim.fn.getline(l):match("^%s*[-*+] ") and vim.fn.indent(l) >= indent
	end
	local function is_child(l)
		return in_list(l) and vim.fn.indent(l) > indent
	end
	local last = row
	while is_child(last + 1) do last = last + 1 end

	local dest = last
	if was_done then
		while is_child(dest + 1) or (in_list(dest + 1) and is_done(dest + 1)) do dest = dest + 1 end
	else
		dest = row - 1
		while in_list(dest) do dest = dest - 1 end
	end
	if dest ~= last and dest ~= row - 1 then
		vim.cmd(("silent %d,%dmove %d"):format(row, last, dest))
		vim.fn.cursor(row, 1)
	end
end

return M
