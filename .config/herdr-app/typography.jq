# Ghostty prints percent adjustments as floats, e.g. 14.999999999999991%.
# Herdr uses a multiplier on the same terminal grid at 100% zoom.
def first_value($key):
  first(split("\n")[] | select(startswith($key + " = ")) | ltrimstr($key + " = "));
def scale($key):
  (first_value($key) // "") as $v
  | if $v == "" then 1
    elif $v | endswith("%") then ((100 + ($v | rtrimstr("%") | tonumber)) * 100 | round) / 10000
    else error("Expected a percentage for Ghostty " + $key) end;
{
  zoom: 1,
  # Use the installed static faces and their own icons. Herdr fits fallback
  # symbols to individual cells, changing their size in Powerlevel10k.
  font: (first_value("font-family") | if . == "JetBrains Mono" then "JetBrainsMono Nerd Font" else . end),
  font_size: (first_value("font-size") | tonumber),
  font_weight: 400,
  font_weight_bold: 700,
  terminal_line_height: scale("adjust-cell-height"),
  terminal_cell_width: scale("adjust-cell-width")
}
