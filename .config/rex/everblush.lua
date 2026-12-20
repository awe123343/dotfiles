-- Run once from the Mac command palette after importing the Ghostty theme.
-- Reloading the keymap must leave any later appearance changes alone.
rex.action{
  name = "apply_everblush",
  title = "Apply Everblush Appearance on Mac",
  description = "Select the imported theme, match Ghostty typography and use compact tabs.",
  run = function()
    local function set(key, value)
      rex.client.queue("client.setting." .. key, { value = value })
    end
    rex.client.queue("client.theme.change", { name = "Everblush" })
    set("terminal.typography.font", "JetBrains Mono")
    set("terminal.typography.size", 13)
    set("terminal.typography.line_height", 15)
    set("terminal.colors.contrast", false)
    set("terminal.colors.display_p3", false)
    set("interface.appearance.tint", true)
    set("interface.tab_behavior.fill", false)
    set("interface.tabs.count", 3)
  end,
}

-- Sample only on demand. Never substitute the Mac's metrics for a remote host.
local function metrics(ctx, block)
  local exec = rex.exec
  if ctx.server then exec = rex.exec.session end
  if not exec then return end
  local host = rex.call("server.status")
  if not host or not block.host_id or block.host_id ~= host.host_id then return end

  local result = exec({ "/bin/sh", "-c", [[
    file=$HOME/.config/herdr/metrics.sh
    if [ -r "$file" ]; then exec /bin/sh "$file"; fi
  ]] }, { timeout = 3 })
  if not result or not result.ok then return end
  -- rex.exec returns stdout, while rex.exec.session returns output.
  local cpu, battery = (result.stdout or result.output or ""):match("^(%d*)|(%d*)%s*$")
  local parts = {}
  if tonumber(cpu) then table.insert(parts, "CPU " .. cpu .. "%") end
  if tonumber(battery) then table.insert(parts, "Battery " .. battery .. "%") end
  if #parts > 0 then return table.concat(parts, "   ·   ") end
end

local function directory(cwd, home)
  if not cwd or not home then return cwd end
  if cwd == home then return "~" end
  if cwd:sub(1, #home + 1) == home .. "/" then return "~" .. cwd:sub(#home + 1) end
  return cwd
end

return function(ctx, pane)
  local process = rex.block.call("com.superlogical.terminal", "process", {})
  local fg = process and (process.foreground or process.child)
  local cwd = fg and directory(fg.cwd, process.home)
  local tab = pane.window.label
  if tab:match("^Window %x+$") then
    tab = (cwd and cwd:match("[^/]+$")) or pane.block.label
  end
  local detail = string.format("Tab %d/%d", pane.number, #pane.view.windows)
  if pane.window.zoomed_block_id == ctx.block_id then detail = detail .. " · Zoomed" end

  local items = {
    {
      id = "session.switch", icon = "server", title = pane.view.label,
      detail = ctx.server or "Session", subtitle = metrics(ctx, pane.block),
    },
    { id = "pane.go_to", icon = "window", title = tab, detail = detail },
  }
  if fg then
    table.insert(items, { id = "pane.view_activity", icon = "terminal", title = fg.name, detail = "Activity" })
  end
  if cwd then
    table.insert(items, { id = "pane.go_to_directory", icon = "folder", title = cwd, detail = "Directory" })
  end
  local picker = { title = os.date("Everblush   ·   %Y-%m-%d %H:%M"), items = items }
  if ctx.origin == "api" or ctx.origin == "cli" then return picker end
  local choice = rex.ui.pick(picker)
  if choice then rex.client.queue(choice) end
end
