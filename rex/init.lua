-- Keybindings from Zellij (~/dotfiles/zellij/config.kdl), plus Ghostty's cmd+t sequences.

-- Runs an action, then leaves the current mode (Zellij's "...; SwitchToMode Normal").
local function then_exit(action)
  local name = "zellij_" .. action:gsub("%.", "_") .. "_then_exit"
  rex.action{
    name = name,
    title = action .. " and leave mode",
    run = function(ctx, args)
      rex.client.queue(action, {})
      rex.client.queue("client.mode.exit", {})
    end,
  }
  return name
end

-- Always-on keys (Zellij shared_except "locked")
rex.bind("ctrl+cmd+n", "pane.focus", { direction = "left" })
rex.bind("ctrl+cmd+e", "pane.focus", { direction = "down" })
rex.bind("ctrl+cmd+u", "pane.focus", { direction = "up" })
rex.bind("ctrl+cmd+i", "pane.focus", { direction = "right" })
rex.bind("ctrl+cmd+v", "pane.split", { direction = "right" })
rex.bind("ctrl+cmd+b", "pane.split", { direction = "down" })
rex.bind("ctrl+cmd+l", "pane.resize", { direction = "left" })
rex.bind("ctrl+cmd+y", "pane.resize", { direction = "right" })
rex.bind("ctrl+cmd+j", "pane.resize", { direction = "up" })
rex.bind("ctrl+cmd+h", "pane.resize", { direction = "down" })
rex.bind("ctrl+cmd+;", "pane.move", { direction = "up" })
rex.bind("ctrl+cmd+o", "pane.move", { direction = "down" })
rex.bind("ctrl+cmd+enter", "pane.zoom")
rex.bind("cmd+shift+enter", "pane.zoom") -- same as herdr
rex.bind("shift+f12", "pane.zoom") -- hold 3 + tap right_option, same as herdr
rex.bind("ctrl+cmd+/", "pane.close")
rex.bind("ctrl+cmd+,", "client.tab.previous")
rex.bind("ctrl+cmd+.", "client.tab.next")
rex.bind("ctrl+cmd+[", "client.tab.move", { direction = "backward" })
rex.bind("ctrl+cmd+]", "client.tab.move", { direction = "forward" })

-- Zellij tmux mode on ctrl+b; ctrl+b ctrl+b sends ctrl+b to the program.
rex.bind("ctrl+b>ctrl+b", "pane.send_key", { key = "ctrl+b" })
rex.bind("ctrl+b>t", "client.mode.enter", { name = "tab" })
rex.bind("ctrl+b>m", "client.mode.enter", { name = "move" })
rex.bind("ctrl+b>p", "client.mode.enter", { name = "pane", once = true })
rex.bind("ctrl+b>s", "client.mode.enter", { name = "session", once = true })
rex.bind("ctrl+b>r", "client.tab.rename")
rex.bind("ctrl+b>w", "session.switch")
rex.bind("ctrl+b>n", "client.tab.new")
rex.bind("ctrl+b>,", "client.tab.previous")
rex.bind("ctrl+b>.", "client.tab.next")

-- Zellij pane mode (every key leaves the mode)
rex.mode("pane", { exclusive = true })
rex.bind("pane/enter", "client.mode.exit")
rex.bind("pane/escape", "client.mode.exit")
rex.bind("pane/l", "pane.minimize_all_floating")
rex.bind("pane/shift+l", "pane.float")
rex.bind("pane/r", "pane.rename")

-- Zellij tab mode
rex.mode("tab", { exclusive = true })
rex.bind("tab/enter", "client.mode.exit")
rex.bind("tab/escape", "client.mode.exit")
rex.bind("tab/h", "client.tab.previous")
rex.bind("tab/left", "client.tab.previous")
rex.bind("tab/,", "client.tab.previous")
rex.bind("tab/l", "client.tab.next")
rex.bind("tab/right", "client.tab.next")
rex.bind("tab/.", "client.tab.next")
rex.bind("tab/n", then_exit("client.tab.new"))
rex.bind("tab//", then_exit("client.tab.close"))
rex.bind("tab/b", then_exit("pane.move_to_new_tab"))
rex.bind("tab/r", then_exit("client.tab.rename"))
rex.bind("tab/[", "client.tab.move", { direction = "backward" })
rex.bind("tab/]", "client.tab.move", { direction = "forward" })

-- Zellij move mode
rex.mode("move", { exclusive = true })
rex.bind("move/enter", "client.mode.exit")
rex.bind("move/escape", "client.mode.exit")
rex.bind("move/n", "pane.move", { direction = "left" })
rex.bind("move/e", "pane.move", { direction = "down" })
rex.bind("move/u", "pane.move", { direction = "up" })
rex.bind("move/i", "pane.move", { direction = "right" })
-- Hold shift to resize instead
rex.bind("move/shift+n", "pane.resize", { direction = "left" })
rex.bind("move/shift+e", "pane.resize", { direction = "down" })
rex.bind("move/shift+u", "pane.resize", { direction = "up" })
rex.bind("move/shift+i", "pane.resize", { direction = "right" })

-- Zellij session mode (every key leaves the mode)
rex.mode("session", { exclusive = true })
rex.bind("session/enter", "client.mode.exit")
rex.bind("session/escape", "client.mode.exit")
rex.bind("session/r", "session.rename")
rex.bind("session/n", "session.new")
rex.bind("session//", "session.close")

-- Ghostty
rex.bind("cmd+t>r", "client.config.reload")
rex.bind("cmd+t>q", "pane.close")
rex.bind("cmd+t>n", "client.window.new")

-- Let cmd+y reach the terminal (nvim blink-cmp accept) instead of Rex preview
rex.unbind("cmd+y")

-- Let cmd+d reach nvim instead of Rex vertical split
rex.unbind("cmd+d")
