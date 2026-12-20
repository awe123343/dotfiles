# Everblush for Rex

The keymap follows tmux 3.8, Oh My Tmux!, [the local overrides](../../.tmux.conf.local)
and vim-tmux-navigator. It runs on Rex Server 1.0.1 and 1.1.0-preview.1.

## Install

From the dotfiles root, with Rex running, copy the directory as a unit.
Keep `everblush.lua` alongside `init.lua`.

```sh
mkdir -p ~/.config/rex
cp -R .config/rex/. ~/.config/rex/
rex config check
rex config reload
rex keymap
```

On a new Mac, import [Everblush](Everblush) once. It uses Ghostty's palette
and [the selection colours](../ghostty/config). Use the app label from
`rex client ls` for `$client`.

```sh
rex -C "$client" do client.theme.import path="$HOME/.config/rex/Everblush"
rex -C "$client" do apply_everblush
```

**Apply Everblush Appearance on Mac** is also in the command palette.
It selects the imported theme, sets JetBrains Mono 13 with +15% line height,
uses sRGB without contrast adjustment, tints the interface and keeps tabs
compact. Reloading the keymap leaves appearance alone.

Match the remaining [Mac settings](https://www.superlogical.com/rex/docs/reference/mac-settings)
once per device. Use horizontal tabs at the bottom. In Advanced Customization
set 6% transparency and 23% blur, with inactive window styles off. The font
fallbacks are Menlo, PingFang HK and PingFang SC. Set left Option to Alt
and enable Copy on Select.

## Shortcuts

Press **Ctrl+B**, release it, then press a key below. Uppercase means Shift.
For `+` on a US keyboard, press Shift and the equals key together.

| After Ctrl+B | Action |
| --- | --- |
| `?` or `/`, `:`, `C` | Show key hints, open the command palette, open Settings |
| `i`, `O`, `B`, `d` | Show Everblush pane info, see activity, toggle toolbar layout, hide Rex |
| `c`, `,`, `1`–`9`, `'`, `.` | New tab in the default directory, rename, select, go to or move by number |
| `Tab`, `Ctrl+H` or Backspace, `Ctrl+L` | Last tab, previous tab, next tab |
| `Ctrl+Shift+H` / `Ctrl+Shift+L` or `Alt+H` / `Alt+L` | Move the tab left / right |
| `Ctrl+C`, `$`, `(` / `)`, `Shift+Tab` | New session, rename, previous / next, last session on this server |
| `s` or `Ctrl+F`, `w` or `f` or `q` | Switch session, search across tabs and panes |
| `-` or `"`, `_` or `%` or `v` | Split down, split right, keeping the current directory |
| `h j k l` or arrows, `o`, `;` | Focus by direction, cycle, return to the previous pane |
| `H J K L`, Ctrl+arrows, Alt+arrows, `E` | Resize by 2%, 1% or 5% of the split, balance panes |
| `<` / `>` or `{` / `}` | Swap with the previous / next pane in the layer |
| `+` or `z`, `T`, `!` | Toggle zoom, rename the pane, move it to a new tab |
| `@`, `*`, `g` then `0` / `1`–`4` / arrows | Toggle floating, new float, fill / corner / edge. Add Alt to snap to a quarter or half |
| `g` then `,` or `.` | Pick a floating pane position, keeping its size or resizing it |
| `x`, `&` | Confirm closing the pane or the whole tab. Esc cancels |
| `Enter` or `[`, `PageUp` | Enter native copy mode here or one page up |
| `y`, `p` or `]`, `Ctrl+K` | Copy selection, paste the system clipboard, clear scrollback and redraw |
| `e`, `r`, `R` | Edit the session host's config, reload the client config, enter repeat mode |
| `Ctrl+B` | Send Ctrl+B through to the terminal or nested tmux |

Ctrl+A goes to the shell. Cmd+K switches sessions, Cmd+W closes a pane,
Cmd+Shift+K clears scrollback, Cmd+/ sends Space then / to Vim and
Cmd+Shift+/ toggles the sidebar. Direct Ctrl+H/J/K/L and Ctrl+Backslash
go to Vim, fzf or a nested terminal (including SSH and Mosh). Use the
prefix to move Rex focus directly. For Neovim edge navigation the editor
mapping can use `rex focus -s "$REX_BLOCK" --wrap left` and the other
directions. Rex accepts the pane's full block ID as its session target.

Repeat mode stays active until Esc or Enter. In copy mode use `v`,
Ctrl+V, `y` and Esc, with `0` / `$` for line boundaries. The clipboard is
shared with macOS. The tmux buffer stack, layout presets, resurrect
shortcuts (Ctrl+B then Ctrl+R or Ctrl+S) and the locally unbound `n`
have no bindings here.

## Pane info and remote sessions

Ctrl+B then `i` opens a native picker with the session, tab, program,
directory and time. Select a row to switch sessions, jump to a pane,
view activity or browse directories. Rex owns its tab bar. The picker
runs only when requested and does no background polling.

For CPU and battery readings install the optional [shared sampler](../herdr/metrics.sh)
on each session host. It takes about one second and needs only the shell
and system utilities. A desktop without a battery shows CPU alone.

```sh
mkdir -p ~/.config/herdr
cp .config/herdr/metrics.sh ~/.config/herdr/
```

[Mac runs Lua locally, including for remote sessions](https://www.superlogical.com/rex/docs/reference/lua#where-lua-runs).
Install the config on the remote host too for iOS. The Mac's 1.0.1 server
omits remote metrics. With 1.1.0-preview.1, `rex.exec.session` samples on
the session host, even with a 1.0.1 remote server. A block hosted elsewhere
omits metrics to avoid showing numbers from the wrong machine.

## Trying the preview

On 20 December 2026 the Mac **Snapshot** channel offered build 2468
(1.0.2), bundling [Rex Server 1.1.0-preview.1](https://www.superlogical.com/rex/changelog#server-1.1.0-preview.1).
Preview still offered 1.0.1. Snapshot tracks new builds and can move on.
Choose Settings → General → App Version → Update Channel, then check
for updates, or use the Mac client actions below. Save work before
restarting the server. Check the running version with `rex server status`.

```sh
rex -C "$client" do client.update.set_channel channel=snapshot
rex -C "$client" do client.update.check
```

This release adds external terminal blocks. Inspect available flavours
with `rex block types`. A block runs in a pane and has no documented API
for painting the Mac tab bar. Keep any experimental `rex.plugin` declaration
inside `if rex.plugin then ... end` so the same config loads on 1.0.1.
