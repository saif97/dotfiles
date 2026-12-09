return {
	"saghen/blink.cmp",
	commit = "9bcb14b43852a6f2bfd5ac9ef29cb5cf09b1b39b",
	-- optional: provides snippets for the snippet source
	-- LuaSnip is not a dependency so it can load on InsertEnter (see luasnip.lua)
	dependencies = { "rafamadriz/friendly-snippets" },

	-- use a release tag to download pre-built binaries
	-- (the pinned commit above IS tag v1.4.1, so the prebuilt binary still resolves)
	version = "1.*",

	---@module 'blink.cmp'
	---@type blink.cmp.Config
	opts = {
		-- 'default' (recommended) for mappings similar to built-in completions (C-y to accept)
		-- 'super-tab' for mappings similar to vscode (tab to accept)
		-- 'enter' for enter to accept
		-- 'none' for no mappings
		--
		-- All presets have the following mappings:
		-- C-space: Open menu or open docs if already open
		-- C-n/C-p or Up/Down: Select next/previous item
		-- C-e: Hide menu
		-- C-k: Toggle signature help (if signature.enabled = true)
		--
		-- See :h blink-cmp-config-keymap for defining your own keymap
		-- start
		keymap = {
			preset = "default",
			["<Up>"] = {},
			["<Down>"] = {},
			["<D-e>"] = { "select_next", "fallback" },
			["<D-u>"] = { "select_prev", "fallback" },
			["<D-y>"] = { "select_and_accept", "fallback" },
		},

		appearance = {
			-- 'mono' (default) for 'Nerd Font Mono' or 'normal' for 'Nerd Font'
			-- Adjusts spacing to ensure icons are aligned
			nerd_font_variant = "mono",
		},
		-- (Default) Only show the documentation popup when manually triggered
		completion = {
			documentation = { auto_show = true, window = { border = "rounded" } },
			menu = { border = "rounded" },
		},
		signature = { enabled = true },

		snippets = { preset = "luasnip" },

		-- Default list of enabled providers defined so that you can extend it
		-- elsewhere in your config, without redefining it, due to `opts_extend`
		sources = {
			default = { "lsp", "snippets", "path", "buffer" },
			providers = {
				lsp = {
					score_offset = 100,
				},
			},
		},

		-- (Default) Rust fuzzy matcher for typo resistance and significantly better performance
		-- You may use a lua implementation instead by using `implementation = "lua"` or fallback to the lua implementation,
		-- when the Rust fuzzy matcher is not available, by using `implementation = "prefer_rust"`
		--
		-- See the fuzzy documentation for more information
		fuzzy = { implementation = "prefer_rust_with_warning" },
	},
	opts_extend = { "sources.default" },
}
