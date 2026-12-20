local everblush = require("everblush")

-- .tmux.conf.local keeps Ctrl+B and leaves Ctrl+A for the shell.
-- Rex spells shifted characters with the unshifted key, e.g. + is shift+=.
local function prefix(key, action, args)
  rex.bind("ctrl+b>" .. key, action, args)
end

-- An action can target a background pane, or focus can change during a prompt.
local function locate(ctx)
  if not ctx.block_id then return end
  local view = assert(rex.session.view())
  for number, window in ipairs(view.windows) do
    for _, layer in ipairs(window.layers) do
      for index, block in ipairs(layer.blocks or {}) do
        if block.block_id == ctx.block_id then
          return { view = view, window = window, number = number, layer = layer, index = index, block = block }
        end
      end
    end
  end
end

rex.action{
  name = "everblush_info",
  title = "Everblush Pane Info",
  description = "Show the session, tab, program and directory with shortcuts to each.",
  run = function(ctx)
    local pane = locate(ctx)
    if pane then return everblush(ctx, pane) end
  end,
}
prefix("i", "everblush_info")

-- Keep the explicit repeat mode for holding movement and resize keys.
-- Lowercase r reloads the config, as it does in tmux.
rex.mode("repeat", { exclusive = true })
prefix("shift+r", "client.mode.enter", { name = "repeat" })
rex.bind("repeat/enter", "client.mode.exit")
rex.bind("repeat/escape", "client.mode.exit")

local function repeatable(key, action, args)
  prefix(key, action, args)
  rex.bind("repeat/" .. key, action, args)
end

prefix("ctrl+b", "pane.send_key", { key = "ctrl+b" })
prefix("r", "client.config.reload")
prefix("shift+c", "client.settings")
prefix("shift+/", "client.key_hints.show") -- ?
prefix("/", "client.key_hints.show")
prefix("shift+;", "client.palette.toggle") -- :
prefix("d", "client.visibility.toggle")
prefix("shift+b", "client.tab_style.toggle")
prefix("shift+o", "pane.view_activity")

-- Sessions and tabs. Cmd+K keeps Rex's session picker.
prefix("ctrl+c", "session.new")
prefix("shift+4", "session.rename")
prefix("shift+9", "session.previous")
prefix("shift+0", "session.next")
prefix("s", "session.switch")
prefix("ctrl+f", "session.switch")
for _, key in ipairs({ "w", "q", "f" }) do
  prefix(key, "pane.go_to")
end
prefix(",", "client.tab.rename")
prefix("backspace", "client.tab.previous")
repeatable("ctrl+h", "client.tab.previous")
repeatable("ctrl+l", "client.tab.next")
repeatable("ctrl+shift+h", "client.tab.move.backward")
repeatable("ctrl+shift+l", "client.tab.move.forward")
prefix("alt+h", "client.tab.move.backward")
prefix("alt+l", "client.tab.move.forward")
for index = 1, 9 do
  prefix(tostring(index), "client.tab.goto", { index = index })
end

-- .tmux.conf.local starts tabs in the default directory. Native splits
-- keep the pane's working directory. Resolve paths on the session's host.
local function new_tab(ctx, options)
  local window = assert(rex.session.new_window{
    layout = rex.layout.block{ flavor = "com.superlogical.terminal.shell", options = options },
  })
  -- The Mac client can be showing a different tab from the server's active one.
  rex.client.queue("session.select", { session_id = ctx.session_id, window_id = window.window_id })
end
rex.action{
  name = "new_shell_tab",
  title = "New Tab in Default Directory",
  run = function(ctx) new_tab(ctx) end,
}
prefix("c", "new_shell_tab")

rex.action{
  name = "edit_rex_config",
  title = "Edit Host's Rex Config",
  run = function(ctx)
    new_tab(ctx, { command = { "/bin/sh", "-c", [[
      config=${REX_CONFIG:-${XDG_CONFIG_HOME:-$HOME/.config}/rex/init.lua}
      exec "${VISUAL:-${EDITOR:-vi}}" "$config"
    ]] } })
  end,
}
prefix("e", "edit_rex_config")

local function tab_number(title)
  local text = rex.ui.input{ title = title, placeholder = "Tab number" }
  local index = tonumber((text or ""):match("^%s*(%d+)%s*$") or "")
  if index and index > 0 and index < math.huge then return index end
end

rex.action{
  name = "go_to_tab_number",
  title = "Go to Tab Number",
  run = function()
    local index = tab_number("Go to Tab Number")
    if index then rex.client.queue("client.tab.goto", { index = index }) end
  end,
}
prefix("'", "go_to_tab_number")

rex.action{
  name = "move_to_tab_number",
  title = "Move Tab to Number",
  run = function(ctx)
    local index = tab_number("Move Tab to Number")
    if not index then return end
    local pane = locate(ctx)
    if not pane or pane.number == index or index > #pane.view.windows then return end
    local before = pane.view.windows[index < pane.number and index or index + 1]
    assert(rex.session.move_window{
      window_id = pane.window.window_id,
      before_window_id = before and before.window_id,
    })
  end,
}
prefix(".", "move_to_tab_number")

-- Preserve tmux's confirmation on x and &, and Rex's native Cmd+W.
-- Pin the target before prompting in case focus changes while answering.
for key, kind in pairs({ x = "pane", ["shift+7"] = "tab" }) do
  local name = "confirm_close_" .. kind
  rex.action{
    name = name,
    title = "Confirm Close " .. (kind == "pane" and "Pane" or "Tab"),
    run = function(ctx)
      local id = ctx.block_id
      if kind == "tab" then
        local pane = locate(ctx)
        id = pane and pane.window.window_id
      end
      if not id then return end
      local choice = rex.ui.pick{ title = "Close " .. kind .. "?", items = { "No", "Yes" } }
      if choice ~= "Yes" then return end
      if kind == "pane" then
        assert(rex.call("block.close", { session_id = ctx.session_id, block_id = id, undoable = true }))
      else
        assert(rex.session.close_window{ window_id = id, undoable = true })
      end
    end,
  }
  prefix(key, name)
end
prefix("shift+1", "pane.move_to_new_tab") -- !
prefix("shift+2", "pane.float") -- @
prefix("shift+8", "pane.new_floating") -- *
prefix("shift+t", "pane.rename")
prefix("shift+e", "pane.balance")
prefix("o", "pane.focus_next")
prefix("z", "pane.zoom")
prefix("shift+=", "pane.zoom")
for _, key in ipairs({ "-", "shift+'" }) do
  prefix(key, "pane.split", { direction = "down" })
end
for _, key in ipairs({ "shift+-", "shift+5", "v" }) do
  prefix(key, "pane.split", { direction = "right" })
end

-- Use Rex's focus history. Limit the search to the right tab or session.
local function last(ctx, kind)
  local query = {}
  if kind == "session" then
    query.not_session_id = ctx.session_id
  else
    local pane = locate(ctx)
    if not pane then return end
    query.session_id = ctx.session_id
    if kind == "tab" then
      query.not_window_id = pane.window.window_id
    else
      query.window_id = pane.window.window_id
    end
  end
  local previous = assert(rex.call("focus_history.reverse", query))
  if previous.reversed and kind ~= "pane" then
    rex.client.queue("session.select", { session_id = previous.session_id, window_id = previous.window_id })
  end
end

for key, kind in pairs({ [";"] = "pane", tab = "tab", ["shift+tab"] = "session" }) do
  local name = "last_" .. kind
  rex.action{
    name = name,
    title = "Return to Last " .. kind:gsub("^.", string.upper),
    run = function(ctx) last(ctx, kind) end,
  }
  prefix(key, name)
end

-- <, >, { and } swap positions within one layer, including wraparound.
rex.action{
  name = "swap_pane",
  title = "Swap Pane in Layout Order",
  args = { offset = "integer" },
  run = function(ctx, args)
    local pane = locate(ctx)
    if not pane or #pane.layer.blocks < 2 then return end
    local blocks = pane.layer.blocks
    local other = blocks[(pane.index - 1 + args.offset) % #blocks + 1]
    assert(rex.session.swap_blocks{ block_id = ctx.block_id, other_block_id = other.block_id })
  end,
}
for _, key in ipairs({ "shift+,", "shift+[" }) do
  prefix(key, "swap_pane", { offset = -1 })
end
for _, key in ipairs({ "shift+.", "shift+]" }) do
  prefix(key, "swap_pane", { offset = 1 })
end

-- tmux 3.8's g table positions the focused floating pane.
local positions = {
  ["0"] = { 0.5, 0.5, "Centre" },
  ["1"] = { 0, 0, "Top left" }, ["2"] = { 1, 0, "Top right" },
  ["3"] = { 0, 1, "Bottom left" }, ["4"] = { 1, 1, "Bottom right" },
  up = { 0.5, 0, "Top" }, down = { 0.5, 1, "Bottom" },
  left = { 0, 0.5, "Left" }, right = { 1, 0.5, "Right" },
}
local function choose_position(resize)
  local items = {}
  for _, id in ipairs({ "0", "1", "2", "3", "4", "up", "down", "left", "right" }) do
    local title = resize and id == "0" and "Fill" or positions[id][3]
    table.insert(items, { id = id, title = title })
  end
  return rex.ui.pick{ title = resize and "Move and Resize" or "Move", items = items }
end

rex.action{
  name = "place_float",
  title = "Position Floating Pane",
  args = { position = "string?", resize = "boolean?" },
  run = function(ctx, args)
    local pane = locate(ctx)
    if not pane or pane.layer.kind ~= "floating" then return end
    local pos = positions[args.position or choose_position(args.resize)]
    if not pos then return end
    local layer = pane.layer
    local x, y = pos[1], pos[2]
    local w, h = layer.bounds[3], layer.bounds[4]
    if args.resize then
      w, h = x == 0.5 and 1 or 0.5, y == 0.5 and 1 or 0.5
    end
    assert(rex.session.resize_layer{
      layer_id = layer.layer_id,
      bounds = { (1 - w) * x, (1 - h) * y, w, h },
    })
  end,
}
prefix("g>,", "place_float")
prefix("g>.", "place_float", { resize = true })
for key in pairs(positions) do
  prefix("g>" .. key, "place_float", { position = key, resize = key == "0" })
  if key ~= "0" then prefix("g>alt+" .. key, "place_float", { position = key, resize = true }) end
end

-- Enter Rex's native vi copy mode (v, Ctrl+V, y, Esc). Paste uses the system clipboard.
prefix("enter", "pane.copy_mode.enter")
prefix("[", "pane.copy_mode.enter")
rex.action{
  name = "copy_page_up",
  title = "Start Copy Mode One Page Up",
  run = function()
    rex.client.queue("pane.copy_mode.enter")
    rex.client.queue("pane.copy_mode.move", { to = "page_up" })
  end,
}
prefix("pageup", "copy_page_up")
prefix("p", "pane.paste")
prefix("]", "pane.paste")
prefix("y", "pane.copy")
rex.action{
  name = "clear_and_redraw",
  title = "Clear Scrollback and Redraw",
  run = function()
    assert(rex.block.call("com.superlogical.terminal", "clear", {}))
    rex.client.queue("pane.send_key", { key = "ctrl+l" })
  end,
}
prefix("ctrl+k", "clear_and_redraw")
rex.bind("shift+cmd+k", "com.superlogical.terminal.clear")

-- Ghostty's Cmd+/ sends <leader>/ to Vim. Move Rex's sidebar toggle to Cmd+Shift+/.
rex.action{
  name = "vim_comment_toggle",
  title = "Vim: Toggle Comment",
  run = function()
    rex.client.queue("pane.send_key", { key = "space" })
    rex.client.queue("pane.send_key", { key = "/" })
  end,
}
rex.bind("cmd+/", "vim_comment_toggle")
rex.bind("cmd+shift+/", "client.sidebar.toggle")

-- Hand direct navigation to editors, fuzzy finders and nested terminals.
-- Neovim handles the handoff at the edge of its own splits.
local passthrough = {
  vi = true, vim = true, vimx = true, view = true, nvim = true, lvim = true, fzf = true,
  ssh = true, mosh = true, ["mosh-client"] = true, tmux = true, herdr = true, rex = true,
}
rex.action{
  name = "vim_navigate",
  title = "Navigate Vim or Pane",
  args = { direction = "string", key = "string" },
  run = function(ctx, args)
    local p = rex.block.call("com.superlogical.terminal", "process", {})
    local name = p and p.foreground and p.foreground.name
    if name then
      name = name:lower():gsub("^.*/", ""):gsub("%-wrapped$", ""):gsub("diff$", "")
    end
    if name and (passthrough[name] or passthrough[name:gsub("^g?%.?", "")]) then
      rex.client.queue("pane.send_key", { key = args.key })
    elseif args.direction == "last" then
      last(ctx, "pane")
    else
      rex.client.queue("pane.focus", { direction = args.direction, wrap = true })
    end
  end,
}

rex.bind("ctrl+\\", "vim_navigate", { direction = "last", key = "ctrl+\\" })
for key, direction in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  rex.bind("ctrl+" .. key, "vim_navigate", { direction = direction, key = "ctrl+" .. key })
  repeatable(key, "pane.focus", { direction = direction })
  repeatable(direction, "pane.focus", { direction = direction })
  -- Rex measures resize steps in percent of the split.
  repeatable("shift+" .. key, "pane.resize", { amount = 2, direction = direction })
  repeatable("ctrl+" .. direction, "pane.resize", { amount = 1, direction = direction })
  repeatable("alt+" .. direction, "pane.resize", { amount = 5, direction = direction })
end
