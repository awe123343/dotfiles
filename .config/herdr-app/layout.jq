# Keep the native dashboard controls available on demand.
def bar: {id:"work-bottom", type:"block", size:{px:34}, content:{mod:"everbar"}};
def review: error("Review the new \($base) layout before applying Everblush");

if .id != "root" or ([.. | objects | select(.id?=="main" and .content.tab=="active")] | length) != 1
then review else . end
| .cloned_from = {name:$base, version:$version}
| .theme = "everblush"
| .terminal_padding = [8,8]
| if $base == "main" and
     any(.children[] | select(.id=="work") | .children[]; .id=="work-bottom") and
     any(.children[] | select(.id=="work") | .children[]; .id=="tabs" and .content.mod=="sheet-tabs") then
    .title = "Everblush"
    | .preview = "layouts/everblush.svg"
    | (.children[] | select(.id=="work") | .children[] | select(.id=="work-bottom")) = bar
    | (.. | objects | select(.id?=="tabs") | .hidden) = true
    | (.. | objects | select(.id?=="tabs" or .id?=="sidebar") | .background) = "chrome"
    | (.. | objects | select(.id?=="sheet") | .background) = "canvas"
    # The terminal and bottom bar already have matching 8 px insets.
    | del(.children[] | select(.id=="work") | .children[] | select(.id=="work-body")
          | .children[] | select(.id=="sheet-left-margin" or .id=="sheet-right-margin"))
    | .options.pane_gaps.set[] |= del(.sheet.background, .main.background)
  elif $base == "terminals" and .type=="column" and
       any(.children[]; .content.mod=="terminals-bar") and
       all(.children[]; .id!="work-bottom") then
    .title = "Everblush Terminal"
    | .preview = "layouts/everblush-terminal.svg"
    | del(.colors, .font_size)
    | del(.children[] | select(.content.mod=="terminals-bar"))
    | .padding = 0
    | .gap = 0
    | .children += [bar]
  else review end
# The system titlebar keeps window controls and dragging off the terminal grid.
| .titlebar = "system"
| del(.traffic_lights)
# Paint the default background once. The small tint correction matches
# Ghostty's composited #141b1e at 96% on macOS. ANSI cells stay opaque.
| .window_blur = true
| .colors = {background:"#151b1df5", canvas:"#00000000"}
| .background = "canvas"
| .terminal_opacity = 0
| (.. | objects | select(.id?=="main")) |= (
    .background = "canvas"
    | .content.pane |= (
        .background = "canvas"
        | .lone = false
        | .focus_lone = false
        | .radius = 0
        | .border = {width:1, color:"raised"}
        | .focus = {width:1, color:"border"}
        | .gap = 0
        | .veil = 0
      )
  )
