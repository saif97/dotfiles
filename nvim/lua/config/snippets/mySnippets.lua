M = {}

local ls = require("luasnip")
local s = ls.snippet
local sn = ls.snippet_node
local isn = ls.indent_snippet_node
local t = ls.text_node
local i = ls.insert_node
local f = ls.function_node
local c = ls.choice_node
local d = ls.dynamic_node
local r = ls.restore_node
local events = require("luasnip.util.events")
local ai = require("luasnip.nodes.absolute_indexer")
local extras = require("luasnip.extras")
local l = extras.lambda
local rep = extras.rep
local p = extras.partial
local m = extras.match
local n = extras.nonempty
local dl = extras.dynamic_lambda
local fmt = require("luasnip.extras.fmt").fmt
local fmta = require("luasnip.extras.fmt").fmta
local conds = require("luasnip.extras.expand_conditions")
local postfix = require("luasnip.extras.postfix").postfix
local types = require("luasnip.util.types")
local parse = require("luasnip.util.parser").parse_snippet
local ms = ls.multi_snippet
local k = require("luasnip.nodes.key_indexer").new_key

-- Fixed-text snippet: end the LuaSnip session right after expanding, so
-- <Tab>/<S-Tab> (blink snippet_forward/backward) indent instead of jumping.
local function static(trigger, nodes)
	return s(trigger, nodes, {
		callbacks = {
			[-1] = {
				[events.enter] = function()
					vim.schedule(ls.unlink_current)
				end,
			},
		},
	})
end

function M.setup()
	addall()
	addShell()
	addMarkdown()
	addLua()
	addJust()
end

function addall()
	ls.add_snippets("all", {
		static(
			"checkbox",
			t({
				"- [ ] ",
			})
		),
	})
end

function addShell()
	ls.add_snippets("sh", {
		static(
			"she",
			t({
				"#!/bin/bash",
				"set -xe",
			})
		),
	})
end

function addLua()
	ls.add_snippets("lua", {
		s("notify - print", {
			t([[vim.notify("]]),
			i(1),
			t([[")]]),
		}),
		s("nvim require", {
			-- require("catppuccin").setup({}),
			t([[require("]]),
			i(1),
			t([[").setup({]]),
			i(2),
			t("})"),
		}),
	})
end

function addMarkdown()
	local function get_date()
		return os.date("%B %e") -- May 2
	end

	local function day_template(offset)
		local function date_fn()
			return os.date("%A, %B %e", os.time() + offset) -- Monday, May 2
		end

		return {
			t("------------------------"),
			t({"", ""}),
			f(date_fn),
			t({
				"",
				"## What I have for the day",
				"- [ ] ",
				"",
			})
		}
	end

	ls.add_snippets("markdown", {
		static("today", day_template(0)),
		static("tomorrow", day_template(86400)),

		s(
			"task",
			{
				t({ "", "- [ ] " }),
				i(1),
				t({ "", "    - How to approach it:" }),
				t({ "", "    - " }),
				t({ "", "" }),
			}
		),
	})

	ls.add_snippets("markdown", {
		static(
			"date",
			{
				t("------------------------"),
				t({ "", "" }),
				f(get_date),
				t({ "", "" })
			}
		),
	})

	local function get_week()
		local now = os.date("*t")
		local offset = (now.wday + 5) % 7 -- days since Monday
		if offset >= 4 then -- Fri-Sun: plan the coming week
			offset = offset - 7
		end
		local start = os.time({ year = now.year, month = now.month, day = now.day - offset, hour = 12 })
		local finish = start + 6 * 86400
		return "# " .. os.date("%B", start) .. " Week " .. os.date("%-d", start) .. "-" .. os.date("%-d", finish)
	end

	ls.add_snippets("markdown", {
		static("week", { f(get_week), t({ "", "" }) }),
	})
end

function addPython()
	ls.add_snippets("python", {
		static(
			"ignore type",
			t({
				"# type: ignore",
			})
		),
	})
end

function addJust()
	ls.add_snippets("just", {
		s("justfile", {
			t({
				"set shell := ['bash', '-euc']",
				"",
				"default:",
					"    @just --list",
				"",
				""
			}),
			i(1)
		}),
	})
end

return M
