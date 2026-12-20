{
  "cmd-w": "pane.close",
  "ctrl-b": "everbar.prefix",
  "ctrl-h": "everbar.left",
  "ctrl-j": "everbar.down",
  "ctrl-k": "everbar.up",
  "ctrl-l": "everbar.right",
  "ctrl-\\": "everbar.last"
} as $bindings
| .["layout:everblush"] += ($bindings + {"cmd-shift-b":"layout.toggle:tabs"})
| .["layout:everblush-terminal"] += $bindings
