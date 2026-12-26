-- Using Colemak-inspired navigation

require("utils")

-- Helper to define keymappings for all commonly used modes
-- Mode letters:
--   "n" = normal mode (default mode for navigation and commands)
--   "x" = visual mode (character-wise selection)
--   "v" = visual mode (includes visual block mode)
--   "o" = operator-pending mode (waiting for motion after operator like d, c, y)
--   "i" = insert mode
--   "t" = terminal mode
local allModes = { "n", "x", "v", "o" }
local M = {}

-- This is common keymaps between VScode & Nvim
function M.setup()
	map_key("n", "q", "<Nop>", { desc = "Disable 'q' key in normal mode" })
	map_key("n", "s", "<Nop>", { desc = "Disable default 's' behavior" })
	map_key("n", "Q", "q", { desc = "Record macro" })

	-- Basic movement (Colemak-inspired)
	map_key(allModes, "e", "j", { desc = "Move down" })
	map_key(allModes, "u", "k", { desc = "Move up" })
	map_key(allModes, "n", "b", { desc = "Move to the previous word" })
	map_key(allModes, "i", "w", { desc = "Move to the next word" })
	map_key(allModes, "l", "0", { desc = "Move to the beginning of the line" })
	map_key(allModes, "y", "$", { desc = "Move to the end of the line" })

	-- Fast movement
	map_key(allModes, "E", "5j", { desc = "Move down 5 lines" })
	map_key(allModes, "U", "5k", { desc = "Move up 5 lines" })

	-- Insert mode access
	map_key({ "n", "o" }, "o", "i", { desc = "Enter insert mode" })
	map_key("v", "o", "<Esc>i", { desc = "Enter insert mode" })
	map_key("n", "<CR>", function()
		return vim.bo.buftype == "terminal" and "i" or "o"
	end, { desc = "", expr = true })
	map_key({ "x", "v" }, "<CR>", function()
		return vim.bo.buftype == "terminal" and "<Esc>i" or "o"
	end, { desc = "", expr = true })
	-- [[ Section: Editing ]]

	-- Indentation (visual modes keep selection with gv)
	map_key({ "n", "o" }, "<Tab>", ">>", { desc = "Indent" })
	map_key({ "n", "o" }, "<S-Tab>", "<<", { desc = "Unindent" })
	map_key({ "x", "v" }, "<Tab>", ">gv", { desc = "Indent" })
	map_key({ "x", "v" }, "<S-Tab>", "<gv", { desc = "Unindent" })

	-- Undo/Redo
	map_key(allModes, "L", "u", { desc = "Undo" })
	map_key(allModes, "Y", "<C-r>", { desc = "Redo" })

	-- Copy/Cut/Change
	map_key(allModes, "c", "y", { desc = "Copy" })
	map_key(allModes, "x", "d", { desc = "Cut" })
	map_key(allModes, "w", '"_c', { desc = "Change w/o copying to register" })
	map_key(allModes, "W", '"_c', { desc = "Change w/o copying to register" })

	-- Delete without copying to register
	map_key({ "n", "v" }, "d", '"_d', { desc = "Delete without copying" })
	map_key({ "n", "v" }, "<Del>", '"_x', { desc = "Delete without copying" })

	-- Search navigation
	map_key(allModes, "b", "n", { desc = "Next search match" })
	map_key(allModes, "B", "N", { desc = "Previous search match" })
end

function M.setupNvimPreLazy()
	vim.g.bullets_set_mappings = 0
	vim.g.bullets_delete_last_bullet_if_empty = 2
	vim.g.bullets_checkbox_markers = " ○◐●✓"
	vim.g.bullets_custom_mappings = {
		{ "nmap", "<CR>",      "<Plug>(bullets-newline)" },
		{ "imap", "<CR>",      "<Plug>(bullets-newline)" },
		{ "nmap", "<leader>x", "<Cmd>lua require('todos').toggle()<CR>" },

		{ "nmap", "<TAB>",     "<Plug>(bullets-demote)" },
		{ "imap", "<TAB>",     "<Plug>(bullets-demote)" },
		{ "vmap", "<TAB>",     "<Plug>(bullets-demote)" },

		{ "nmap", "<S-TAB>",   "<Plug>(bullets-promote)" },
		{ "imap", "<S-TAB>",   "<Plug>(bullets-promote)" },
		{ "vmap", "<S-TAB>",   "<Plug>(bullets-promote)" },
	}
end

function M.setupNvim()
	-- Smart comment deletion: delete empty comment line before inserting newline
	-- Now works since blink-cmp uses <C-y> instead of <CR>
	-- vim.keymap.set('i', '<CR>', function()
	-- 	if is_empty_comment_line() then
	-- 		return '<C-u><CR>'
	-- 	end
	-- 	return '<CR>'
	-- end, { expr = true, desc = "Smart comment deletion" })

	-- Clear highlights and close panels
	-- Insert mode: escape to normal first, then trigger F12 (right_option tap;
	-- moved off F16 — herdr drops the F13–F24 range. F5–F12 forward fine, kept free to extend.)
	map_key("i", "<F12>", "<Esc>", { desc = "Escape to normal mode" })
	-- Other modes: directly execute the function
	map_key(allModes, "<F12>", function()
		vim.cmd("nohlsearch")
		vim.diagnostic.hide()
		vim.cmd("Neotree close")
		vim.cmd("fc") -- close open floating windows like Lazy
	end, { desc = "Clear highlights and close panels" })

	-- Focus the herdr agent pane. Normal and visual only: <C-y> accepts a
	-- completion in insert mode (blink.cmp `default` preset), and terminal mode
	-- stays clear so the agent keeps <C-y> as paste. herdr's last_pane chord
	-- brings you back.
	map_key({ "n", "x", "v" }, "<C-y>", function()
		require("herdr").focus()
	end, { desc = "Focus herdr agent" })

	map_key("n", "<leader>is", function()
		require("herdr").select()
	end, { desc = "Select herdr agent" })

	-- Stage context in the agent's prompt. Nothing is submitted: you read it
	-- and press Enter yourself.
	map_key("n", "<leader>if", function()
		require("herdr").send()
	end, { desc = "Send file to herdr agent" })

	map_key("n", "<leader>it", function()
		require("herdr").send({ line = true })
	end, { desc = "Send file and line to herdr agent" })

	map_key({ "x", "v" }, "<leader>iv", function()
		require("herdr").send({ selection = true })
	end, { desc = "Send selection to herdr agent" })

	-- Terminal mode: clear scrollback + screen
	map_key('t', '<D-k>', function()
		local old_scrollback = vim.bo.scrollback
		vim.bo.scrollback = 1
		vim.bo.scrollback = old_scrollback
		vim.api.nvim_feedkeys(
			vim.api.nvim_replace_termcodes('<C-l>', true, true, true),
			't',
			false
		)
	end, { desc = "Clear terminal screen and scrollback" })

	-- Normal mode: enter terminal mode first, then clear
	map_key('n', '<D-k>', function()
		if vim.bo.buftype ~= "terminal" then return end
		vim.api.nvim_feedkeys(
			vim.api.nvim_replace_termcodes('i<D-k>', true, true, true),
			'n',
			false
		)
	end, { desc = "Enter terminal mode and clear" })

	-- Exit terminal mode with Escape
	map_key({ "t" }, "<F12>", "<C-\\><C-n>", { desc = "Exit terminal mode" })
	-- map_key({ "t" }, "<leader><Esc>", "<S-Esc>", { desc = "Send escape key, required in some terminal applications" })

	-- Quick exit
	map_key(allModes, "<leader>qq", ":qa!<CR>", { desc = "Quit all buffers" })
	map_key(allModes, "<leader>qr", ":restart<CR>", { desc = "Restart Nvim" })

	-- [[ Section: Window Management ]]
	-- Window navigation (goes to the most recently used neighbour)
	local mode = { "n", "i", "t" }
	local function focus(dir)
		return "<Cmd>lua require('windowFocus').go('" .. dir .. "')<CR>"
	end
	map_key(mode, "<C-n>", focus("h"), { desc = "Focus left window", escape_insert_terminal = true })
	-- Ghostty: Karabiner turns ctrl+i into cmd+shift+i (<D-I>). Herdr.app sends a
	-- distinct ctrl+i (herdr-app/keys.json). Jump-forward stays on <C-.>.
	map_key(mode, "<D-I>", focus("l"), { desc = "Focus right window", escape_insert_terminal = true })
	-- Rex sends Tab and ctrl+i as the same byte, so mapping <C-i> there hijacks Tab.
	if vim.env.TERM_PROGRAM ~= "rex" then
		map_key(mode, "<C-i>", focus("l"), { desc = "Focus right window", escape_insert_terminal = true })
	end
	map_key(mode, "<C-e>", focus("j"), { desc = "Focus lower window", escape_insert_terminal = true })
	map_key(mode, "<C-u>", focus("k"), { desc = "Focus upper window", escape_insert_terminal = true })
	-- Window resizing
	local resizeMultiplier = 10
	local modes = { "n", "i", "t" }
	map_key(modes, "<D-n>", resizeMultiplier .. "<C-w><", { desc = "Decrease window width", stay_in_insert = true })
	map_key(modes, "<D-i>", resizeMultiplier .. "<C-w>>", { desc = "Increase window width", stay_in_insert = true })
	map_key(modes, "<D-e>", resizeMultiplier .. "<C-w>-", { desc = "Decrease window height", stay_in_insert = true })
	map_key(modes, "<D-u>", resizeMultiplier .. "<C-w>+", { desc = "Increase window height", stay_in_insert = true })
	map_key("n", "wh", "<C-w>s", { desc = "Window split Horizontally" })
	map_key("n", "wv", "<C-w>v", { desc = "Window split Vertically" })
	map_key("n", "w/", "<C-w>q", { desc = "Window close" })

	-- ── tab stuff ───────────────────────────────────────────────────────
	map_key("n", "tn", ":tabnew<CR>", { desc = "Tab New" })
	map_key("n", "t/", ":tabclose<CR>", { desc = "Tab Quit" })
	map_key("n", "t.", ":tabn<CR>", { desc = "Tab next" })
	map_key("n", "t,", ":tabp<CR>", { desc = "Tab previous" })
	map_key("n", "tr", ":TabRename ", { desc = "Tab rename" })

	-- [[ Section: Buffer Navigation ]]
	-- Buffer switching
	map_key({ "n", "i" }, "<D-.>", ":bnext<CR>", { desc = "Next buffer" })
	map_key({ "n", "i" }, "<D-,>", ":bprevious<CR>", { desc = "Previous buffer" })

	-- Back & worth in jumplist
	map_key(allModes, "<C-,>", "<C-o>", { desc = "Go back" })
	map_key(allModes, "<C-.>", "<C-i>", { desc = "Go back" })

	-- [[ Section: File Explorer and Projects ]]

	map_key({ "n" }, "<leader>e", ":Neotree filesystem focus left<CR>", { desc = "Open file explorer" })

	-- [[ Section: Snacks Integration ]]

	local picker = require("snacks").picker
	local defaultPickerConfig = {
		follow = true,
		hidden = true,
	}
	map_key("n", "sf", function() picker.files(defaultPickerConfig) end, { desc = "Search Files" })
	map_key("n", "sg", function() picker.grep(defaultPickerConfig) end, { desc = "Search by Grep" })
	map_key("n", "sw", picker.grep_word, { desc = "Search current Word" })
	map_key("n", "s.", picker.recent, { desc = 'Search recent files ("." for repeat)' })
	map_key("n", "sh", picker.help, { desc = "Search Help" })
	map_key("n", "sk", picker.keymaps, { desc = "Search Keymaps" })
	map_key("n", "sd", picker.diagnostics, { desc = "Search Diagnostics" })
	map_key("n", "<leader>sd", function() Snacks.picker.diagnostics() end, { desc = "Search Diagnostics" })
	map_key("n", "sr", picker.resume, { desc = "Search Resume" })
	map_key("n", "sb", function()
		picker.git_branches({
			layout = {
				preset = "vscode"
			}
		})
	end, { desc = "Search Branches" })
	map_key("n", "ss", Snacks.picker.spelling, { desc = "Search Spell" })
	map_key("n", "sn", picker.notifications, { desc = "Search notify" })
	map_key({ "n" }, "sc", picker.commands, { desc = "Search Commands" })
	map_key("n", "<leader>gi", function() picker.gh_issue() end, { desc = "GitHub Issues (open)" })
	map_key("n", "<leader>gI", function() picker.gh_issue({ state = "all" }) end, { desc = "GitHub Issues (all)" })
	map_key("n", "<leader>gp", function() picker.gh_pr() end, { desc = "GitHub Pull Requests (open)" })
	map_key("n", "<leader>gP", function() picker.gh_pr({ state = "all" }) end, { desc = "GitHub Pull Requests (all)" })
	map_key({ "n" }, "<C-h>", Snacks.lazygit.open, { desc = "open LazyGit" })
	map_key({ "n" }, "<leader>ll", Snacks.lazygit.log, { desc = "open Lazygit Log" })
	map_key({ "n" }, "<leader>lf", Snacks.lazygit.log_file, { desc = "open Lazygit File" })
	map_key({ "n" }, "<leader>ld", function()
		Snacks.terminal("lazydocker", {
			win = {
				title = " LazyDocker ",
				title_pos = "center",
			}
		})
	end, { desc = "open LazyDocker" })

	map_key({ "n" }, "<leader>hk", function()
		Snacks.terminal("hunk show", {
			win = {
				title = " Hunk diff ",
				title_pos = "center",
			}
		})
	end, { desc = "open Hunk diff" })

	map_key({ "n" }, "<leader>dc", function()
			vim.cmd("DiffviewOpen")
		end,
		{ desc = "open current changes" }
	)

	map_key({ "n" }, "<leader>dm", function()
		-- Repos disagree on the base branch name, so try each in order of preference
		local candidates = { "origin/develop", "origin/main", "origin/master" }
		for _, branch in ipairs(candidates) do
			vim.fn.system({ "git", "rev-parse", "--verify", "--quiet", branch })
			if vim.v.shell_error == 0 then
				vim.cmd("DiffviewOpen " .. branch)
				return
			end
		end
		vim.notify("No " .. table.concat(candidates, "/") .. " branch found", vim.log.levels.WARN)
	end, { desc = "Diff against origin Main branch" })

	map_key({ "n" }, "<leader>db", function()
		local branches = vim.fn.systemlist({
			"git", "for-each-ref",
			"--sort=-committerdate",
			"--format=%(refname:short)",
			"refs/remotes/origin",
		})
		if vim.v.shell_error ~= 0 then
			vim.notify(table.concat(branches, "\n"), vim.log.levels.ERROR)
			return
		end
		branches = vim.tbl_filter(function(branch) return branch ~= "origin/HEAD" end, branches)
		if vim.tbl_isempty(branches) then
			vim.notify("No origin branches found", vim.log.levels.WARN)
			return
		end
		Snacks.picker.select(branches, { prompt = "Diff against origin branch" }, function(branch)
			if not branch then return end
			vim.cmd("DiffviewOpen " .. vim.fn.fnameescape(branch))
		end)
	end, { desc = "Diff against origin Branch" })

	-- [[ Section: LSP Integration ]]

	map_key("n", "<leader>cd", vim.diagnostic.setloclist, { desc = "Code Diagnostic list" })

	-- [[ Section: Plugin-specific ]]

	map_key({ "n" }, "<leader>rf", ":luafile %<CR>", { desc = "Reload File" })

	map_key({ "n" }, "<leader>rs", function()
		require("luasnip").cleanup()
		vim.cmd("luafile %")
		require("config.snippets.mySnippets").setup()
		vim.notify("Reloaded Snippets")
	end, { desc = "Reload Snippets" })

	map_key({ "n" }, "<leader>rk", function()
		vim.cmd("luafile %")
		local keymaps = require("keymaps")
		keymaps.setup()
		keymaps.setupNvim()
		vim.notify("Reloaded Keymaps")
	end, { desc = "Reload Keymaps" })

	map_key({ "n" }, "<leader>ot", ":terminal<CR>", { desc = "Open Terminal" })

	map_key({ "n" }, "<leader>ft", function()
		Snacks.terminal(nil, {
			count = vim.v.count1,
			win = {
				position = "float",
				title = " Terminal ",
				title_pos = "center",
			}
		})
	end, { desc = "Open Terminal" })

	map_key({ "n" }, "<leader>oc", function()
		vim.fn.system("code " .. vim.fn.getcwd())
	end, { desc = "Open project in vsCode" })

	map_key({ "n" }, "<leader>ox", openXCodeProject, { desc = "Open project in Xcode" })
	map_key({ "n" }, "<leader>oa", openAndroidStudioProject, { desc = "Open project in Android studio" })

	-- TODO: Extract this along with neo-tree since they're pretty similar
	map_key({ "n" }, "<leader>od", function()
		file_dir = vim.fn.expand("%:h")
		vim.fn.system("open " .. file_dir)
	end, { desc = "Open Directory of the current file" })

	map_key({ "n" }, "<leader>of", function()
		local filepath = vim.fn.expand("%:p")
		vim.fn.system("open " .. vim.fn.shellescape(filepath))
		vim.notify("opening: " .. filepath)
	end, { desc = "Open file with system default application" })

	map_key({ "n" }, "<leader>pd", function()
		file_dir = vim.fn.expand("%:p:h")
		vim.fn.setreg("+", file_dir)
		vim.notify("Copied: " .. file_dir)
	end, { desc = "copy absolute file Path Directory" })

	map_key({ "n" }, "<leader>pn", function()
		local file_name = vim.fn.expand("%:t")
		vim.fn.setreg("+", file_name)
		vim.notify("Copied: " .. file_name)
	end, { desc = "copy Path Filename" })

	map_key({ "n" }, "<leader>pr", function()
		file_dir = vim.fn.expand("%:~:.")
		vim.fn.setreg("+", file_dir)
		vim.notify("Copied: " .. file_dir)
	end, { desc = "copy Path Relative to the selected file" })

	map_key({ "n" }, "<leader>pp", function()
		local cwd = vim.fn.getcwd()
		vim.fn.setreg("+", cwd)
		vim.notify("Copied: " .. cwd)
	end, { desc = "copy Path to project directory" })

	map_key({ "n" }, "<leader>pa", function()
		local file_path = vim.fn.expand("%:p")
		vim.fn.setreg("+", file_path)
		vim.notify("Copied: " .. file_path)
	end, { desc = "copy Path Absolute to file" })

	map_key({ "n" }, "<leader>pl", function()
		local location = ("%s:%d:%d"):format(vim.fn.expand("%:p"), vim.fn.line("."), vim.fn.col("."))
		vim.fn.setreg("+", location)
		vim.notify("Copied: " .. location)
	end, { desc = "copy Path with Line and column" })

	-- [[ Section: Insert mode text editing ]]
	map_key({ "i" }, "<D-l>", "<Home>", { desc = "" })
	map_key({ "i" }, "<D-y>", "<End>", { desc = "" })

	-- support for option + backspace & delete
	map_key("i", "<M-Del>", "<C-o>dw", { desc = "" })

	-- support for option + arrows to move words
	map_key("i", "<M-f>", "<C-right>", { desc = "" })
	map_key("i", "<M-b>", "<C-left>", { desc = "" })

	map_key({ "n" }, "<leader>wn", ":wincmd p<CR>", { desc = "Window go to Next window - switches back & forth" })

	map_key({ "n", "i" }, "<M-Up>", ":m .-2<CR>==", { desc = "move line up" })
	map_key({ "n", "i" }, "<M-Down>", ":m .+1<CR>==", { desc = "move line down" })

	map_key("n", "<D-d>", "<Cmd>co.<Cr>", { desc = "Dublicate line at cursor" })

	map_key(allModes, "<D-a>", "<Esc>ggVG", { desc = "Select all text" })

	-- Incremental selection (built-in treesitter |v_an| / |v_in|, LSP selectionRange fallback).
	-- remap = true is required: an/in are Lua default *mappings*, so noremap would skip them.
	map_key("n", "<BS>", "van", { desc = "Select node under cursor", remap = true })
	map_key({ "x", "v" }, "<BS>", "an", { desc = "Grow selection to parent node", remap = true })
	-- <M-BS> is the fallback: not every terminal/multiplexer forwards shift+backspace distinctly
	map_key({ "x", "v" }, "<S-BS>", "in", { desc = "Shrink selection to child node", remap = true })
	map_key({ "x", "v" }, "<M-BS>", "in", { desc = "Shrink selection to child node", remap = true })

	map_key({ "n", "v" }, "<Leader>cb", "<Cmd>CBccbox<CR>", { desc = "Code Box" })
	map_key({ "n", "v" }, "<Leader>ct", "<Cmd>CBllline<CR>", { desc = "Code Table" })
	-- Simple line
	map_key("n", "<Leader>cl", "<Cmd>CBline<CR>", { desc = "Code Line" })
	-- Marked comments
	map_key({ "n", "v" }, "<Leader>cm", "<Cmd>CBllbox14<CR>", { desc = "Code Marked comments" })

	-- ── Git stuff ───────────────────────────────────────────────────────
	map_key({ "n" }, "<leader>owr", openGitRemote, { desc = "Open Web Remote" })
	map_key({ "n" }, "<leader>owu", openGitUpstream, { desc = "Open Web Upstream" })
	map_key({ "n" }, "<leader>owb", openGitBranch, { desc = "Open Web Branch" })
	map_key({ "n" }, "<leader>owt", openJiraTicket, { desc = "Open Web Ticket (Jira)" })


	local gs = require("gitsigns")
	map_key({ "n", "v" }, "<leader>fD", function() vim.lsp.buf.format({ async = true }) end,
		{ desc = "Formate full Document" })

	map_key({ "n", "v" }, "<leader>fd", function()
			for _, hunk in ipairs(gs.get_hunks() or {}) do
				vim.lsp.buf.format({
					range = {
						start = { hunk.added.start, 0 },
						["end"] = { hunk.added.start + hunk.added.count, 0 }
					}
				})
			end
		end,
		{ desc = "Formate full Document" })
end

function M.setupLsp(event)
	-- NOTE: Remember that Lua is a real programming language, and as such it is possible
	-- to define small helper and utility functions so you don't have to repeat yourself.
	--
	-- In this case, we create a function that lets us more easily define mappings specific
	-- for LSP related items. It sets the mode, buffer and description for us each time.
	local map = function(keys, func, desc, mode)
		mode = mode or "n"
		vim.keymap.set(mode, keys, func, { buffer = event.buf, desc = "LSP: " .. desc })
	end

	-- Jump to the definition of the word under your cursor.
	--  This is where a variable was first declared, or where a function is defined, etc.
	--  To jump back, press <C-t>.
	local picker = require("snacks").picker
	map("gd", picker.lsp_definitions, "Goto Definition")
	map("ge", function()
		local _, winid = vim.diagnostic.open_float()
		if winid then
			vim.api.nvim_set_current_win(winid)
		end
	end, "Goto Errors")

	-- Find references for the word under your cursor.
	map("gr", picker.lsp_references, "Goto References")

	-- Jump to the implementation of the word under your cursor.
	--  Useful when your language has ways of declaring types without an actual implementation.
	map("gI", picker.lsp_implementations, "Goto Implementation")

	-- Jump to the type of the word under your cursor.
	--  Useful when you're not sure what type a variable is and you want to see
	--  the definition of its *type*, not where it was *defined*.
	map("<leader>D", picker.lsp_type_definitions, "Type Definition")

	-- Fuzzy find all the symbols in your current document.
	--  Symbols are things like variables, functions, types, etc.
	map("<leader>ds", picker.lsp_symbols, "Document Symbols")

	-- Fuzzy find all the symbols in your current workspace.
	--  Similar to document symbols, except searches over your entire project.
	map("<leader>ws", picker.lsp_workspace_symbols, "Workspace Symbols")

	-- Rename the variable under your cursor.
	--  Most Language Servers support renaming across files, etc.
	map("<leader>rn", vim.lsp.buf.rename, "Rename")

	-- Execute a code action, usually your cursor needs to be on top of an error
	-- or a suggestion from your LSP for this to activate.
	map("<leader>ca", vim.lsp.buf.code_action, "Code Action", { "n", "x" })

	-- WARN: This is not Goto Definition, this is Goto Declaration.
	--  For example, in C this would take you to the header.
	map("gD", vim.lsp.buf.declaration, "Goto Declaration")

	map("<leader>th", function()
		vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled({ bufnr = event.buf }))
	end, "Toggle inlay Hints")
end

return M
