-- Superlogical Rex. Both prefixes work when connecting to a Linux host.
-- Rex closes the focused terminal and removes empty tabs and sessions.
-- Use the native warning so it identifies the actual target.
local function send(chord, key)
  rex.bind(chord, "pane.send_key", {key = key})
end

-- Select tabs and sessions directly without typing in the sidebar filter.
rex.mode("sidebar", { exclusive = true })
rex.bind("sidebar/up", "client.tab.previous")
rex.bind("sidebar/down", "client.tab.next")
rex.bind("sidebar/left", "session.previous")
rex.bind("sidebar/right", "session.next")
rex.bind("sidebar/enter", "client.mode.exit")
rex.bind("sidebar/esc", "client.mode.exit")

for _, mod in ipairs({"cmd", "ctrl"}) do
  local prefix = mod .. "+w>"
  rex.bind(prefix .. "w", "client.mode.enter", { name = "sidebar" })
  rex.bind(prefix .. "enter", "session.switch")
  for _, chord in ipairs({"n", "shift+n"}) do
    rex.bind(prefix .. chord, "session.new")
  end
  rex.bind(prefix .. "c", "client.tab.new")
  rex.bind(prefix .. "shift+right", "client.tab.next")
  for _, direction in ipairs({"left", "down", "up", "right"}) do
    rex.bind(prefix .. direction, "pane.focus." .. direction)
  end
  rex.bind(prefix .. "shift+[Backslash]", "pane.split.right")
  rex.bind(prefix .. "-", "pane.split.down")
  rex.bind(prefix .. "x", "client.close")
  rex.bind(prefix .. "shift+x", "client.close")
  rex.bind(prefix .. "[BracketLeft]", "pane.copy_mode.enter")
  rex.bind(mod .. "+shift+space", "pane.copy_mode.enter")
  send(mod .. "+k", "ctrl+l")
end
-- Route the Mac client's alternate close shortcut to the focused terminal.
rex.bind("alt+cmd+w", "client.close")
rex.bind("copy_mode/space", "pane.copy_mode.select", {mode = "char"})
send("cmd+shift+left", "shift+home")
send("cmd+shift+right", "shift+end")
send("cmd+shift+up", "ctrl+shift+home")
send("cmd+shift+down", "ctrl+shift+end")
-- Leave native clipboard, interrupt and unmodified selection keys intact.
-- Override Rex's tab reorder shortcuts so the editor gets these movements.
send("ctrl+shift+up", "ctrl+shift+up")
send("ctrl+shift+down", "ctrl+shift+down")
