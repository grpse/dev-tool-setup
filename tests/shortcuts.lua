local keys = {}
rex = {
  mode = function(name, options) assert(name == "sidebar" and options.exclusive) end,
  bind = function(key, action, args)
    if action == "client.mode.enter" then assert(args.name == "sidebar") end
    assert(not keys[key], key)
    keys[key] = action
  end,
}
dofile("init.lua")
for _, prefix in ipairs({"cmd+w>", "ctrl+w>"}) do
  assert(keys[prefix .. "w"] == "client.mode.enter")
  assert(keys[prefix .. "enter"] == "session.switch")
  assert(keys[prefix .. "n"] == "session.new")
  for key in pairs(keys) do
    assert(not key:find(prefix .. "w>", 1, true))
  end
  assert(keys[prefix .. "-"] == "pane.split.down")
  assert(keys[prefix .. "x"] == "client.close")
  assert(keys[prefix .. "shift+x"] == "client.close")
end
assert(keys["alt+cmd+w"] == "client.close")
for _, action in pairs(keys) do
  assert(action ~= "session.close" and action ~= "client.tab.close")
end
assert(keys["sidebar/up"] == "client.tab.previous")
assert(keys["sidebar/down"] == "client.tab.next")
assert(keys["sidebar/left"] == "session.previous")
assert(keys["sidebar/right"] == "session.next")
assert(keys["sidebar/enter"] == "client.mode.exit")
assert(keys["sidebar/esc"] == "client.mode.exit")
