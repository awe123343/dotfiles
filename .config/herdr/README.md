# Everblush for Herdr

Tested with Herdr TUI 0.9.5, Herdr App 0.1.21 and Mosh 1.4.0.
Use the checkout as the source of truth. The App and the TUI have separate
sessions and different configuration formats.

## Install or refresh

Install jq and Herdr. Launch the App once and keep it open for App installs.
The Brewfile includes `font-jetbrains-mono` for Ghostty,
`font-jetbrains-mono-nerd-font` for the App terminal and
`font-symbols-only-nerd-font` for the App's status icons. Ghostty supplies
the symbols for tmux and the TUI. Run from the dotfiles root.

```sh
.config/herdr/apply.sh       # both
.config/herdr/apply.sh tui   # also suitable for a Linux Mosh host
.config/herdr/apply.sh app   # App plus shared metrics
```

The installer prints the backup location for replaced files. It owns the
TUI config.toml and helper scripts. Make persistent changes here before
reapplying. Each App install builds two personal layouts from the installed
originals and merges shortcuts into their two sections in keys.json.

| Settings → Look | Base | Controls |
| --- | --- | --- |
| Everblush | `main` | Spaces and Agents sidebar, optional toolbar with Files and Changes |
| Everblush Terminal | `terminals` | Full-width terminal with a space picker in the bottom bar |

Press **Ctrl+B then Shift+B** to switch between these views without changing
the selected terminal. Reapplying from Terminals or Everblush Terminal keeps
the compact view. Other layouts select Everblush. Both show one bottom tab
bar by default. A single pane is frameless. Splits keep their native pane
controls and use thin grey borders. In Everblush, click the layers icon next
to + or press Cmd+Shift+B to show or hide the original dashboard toolbar.
It includes the native tab strip, Files, Changes and the new-tab menu.
Reapply after Herdr upgrades to pick up upstream layout changes. Herdr treats
edited keys.json as user-owned, so review new default shortcuts on upgrade.

The App installer merges typography into settings.json and resets zoom to
100%. It reads the first font family, size and cell adjustments from
`ghostty +show-config --changes-only=false`, falling back to the checked-in
Ghostty config when its CLI is absent. For JetBrains Mono it selects
`JetBrainsMono Nerd Font` so Herdr can use separate regular and bold faces
and draw Powerlevel10k icons at their designed size. Leave a space after
wide icons to keep them clear of the next character. The Mono variant
shrinks them to one cell. Other font families pass through unchanged.
This profile uses size 13, weights 400 and 700, and 1.15 row height.
These settings apply wherever a layout leaves them unset. The TUI inherits
the host terminal's font and spacing, including over Mosh.

On macOS the installer sets `AppleFontSmoothing` to `0` for Herdr App
only if the app has no explicit value. This avoids extra stroke thickening
while retaining antialiasing. Quit and reopen the App once when prompted.
The setting affects all Herdr windows. Sounds, machines, agent integrations
and sessions stay local.

Both App layouts share one translucent background across the terminal and
the bottom bar. Only the pills paint their own backgrounds. The terminal
and the bar have matching 8 px side insets. Keep the system title bar on
macOS. With `"titlebar": "none"`, the window buttons cover the first prompt
when the sidebar and toolbar are hidden.

Both layouts enable native window blur. Herdr 0.1.21 paints over the window
background when terminal opacity is nonzero. Keep the canvas, pane and
intervening layers transparent, even with pane gaps enabled.
The layout tint `#151b1df5` matches Ghostty's
`#141b1e` at 0.96 opacity over black, grey and white on this Mac. Explicit
ANSI backgrounds stay solid. Herdr's blur has a wider radius and only an
on/off setting. The tint is calibrated here, independent of the font sync.

If nvim is installed, the installer also places herdr-navigation.lua in
the Neovim data directory under site/plugin. It activates inside Herdr
TUI or local herdr-core terminals with herdr-app available and skips tmux.
Open a new Neovim for mapping changes. Vim and fzf receive the control keys
directly. Only Neovim has the extra window-edge handoff.

## Keys

Ctrl+B is the only prefix. Ctrl+A stays with the shell. Press Ctrl+H/J/K/L
directly for editor-aware movement, or use the prefix to bypass the editor.
Nested ssh, mosh, tmux and herdr receive the direct movement keys.

| After Ctrl+B | Action |
| --- | --- |
| c, comma, 1–9 | Create, rename or select a tab |
| Ctrl+H / Ctrl+L | Previous / next tab |
| Ctrl+Shift+H / L or Alt+H / L | Move the tab left / right |
| - or ", _ or % | Split down, split right |
| h j k l, arrows | Focus a pane |
| H J K L | Resize towards that direction |
| < >, o, ; | Swap with previous/next, cycle, return to previous pane |
| z or + | Toggle zoom |
| Enter or [ | Copy mode. Move with hjkl, set the anchor with v, copy with y, cancel with Esc |
| x, & | Close pane, close tab |
| Ctrl+C, $, ( or ) | New space, rename space, previous or next space |
| s or w, g, b | Picker, go to, toggle sidebar (picker in Everblush Terminal) |
| Shift+B | Switch Everblush ↔ Everblush Terminal in the App |
| C, ?, d | Settings, help, detach (hide the App on macOS) |

In both App views Cmd+W closes only the focused pane. The tab closes when
its last pane closes. To close the whole tab with confirmation use Ctrl+B
then &. The stock context menu reads global key hints, so its tab Close
item can still show Cmd+W. Clicking that item targets the entire tab.
Click + to create a tab, right-click a tab for its menu, or click the
green space pill to open the picker. A dot indicates agent activity.

The lower bar adds numbered tabs, directory, foreground program,
CPU, space, battery and time. The red space segment indicates prefix/copy
mode. The clock is local to the App. For connected machines the metrics
script runs there if installed. Use Cmd+Shift+L to cycle back to main.
The App uses Tab for the last tab, Shift+Tab for the last space, p or ]
for paste and : for the palette. If a width change leaves a duplicate
Powerlevel10k prompt, Ctrl+B then Ctrl+K redraws the shell.

The TUI starts with a full-width terminal. Prefix+b toggles the Spaces and
Agents dashboard. A saved sidebar preference can override the startup default.
The TUI keeps its native rectangular tabs and plain-text status. It drops
detail at narrow widths and hides battery on systems without one. Tab uses
Herdr's global last pane, which can cross tabs. Ctrl+backslash also uses
last pane. Use prefix+r to reload, R for resize mode, O to jump to a
notification, Ctrl+K to clear, and the outer terminal's paste shortcut.
New tabs and splits follow the working directory.
There is no tmux buffer stack, repeat table or TPM restore command.

## Session recovery

Both App layouts show the same spaces. Each machine's Core
[saves its tabs and splits automatically](https://github.com/herdrdev/herdr-app/blob/v0.1.21/defaults/AGENTS.md#the-model-spaces-tabs-terminals).
Use Cmd+Q to quit the App and leave the terminals running. Cmd+W and
`exit` close a pane and remove it from the saved layout.

After a reboot, reopen Herdr and reconnect any remote machines. App panes
have `keep` enabled. Lost terminals get a new shell in their last directory
unless the program supplied a supported resume command. Restart ordinary
jobs on the machine that rebooted. When only the Mac reboots, the Core on
`desktop` can keep remote jobs running. Keep session data out of Git.

The [TUI](https://herdr.dev/tui/docs/session-state/) saves its own
`session.json` and keeps up to 48 earlier layouts in `session-snapshots/`.
These snapshots only apply to TUI sessions.

## Ghostty and Mosh

For an App-only remote, copy just the metrics helper from the dotfiles root.
Replace `desktop` with the machine name from `hc machine ls`.

```sh
hc exec --on desktop --stdin -- sh -c 'mkdir -p ~/.config/herdr && cat > ~/.config/herdr/metrics.sh' < .config/herdr/metrics.sh
hc exec --on desktop -- sh -c 'sh ~/.config/herdr/metrics.sh'
```

The output is `cpu%|battery%` without percent signs. A desktop can return
`1|` when CPU usage is 1% and there is no battery.

Keep the existing Ghostty Everblush profile and the zsh Mosh alias that maps
xterm-ghostty to xterm-256color. Install the TUI configuration on the host
running Herdr. Run herdr inside that Mosh shell. Use prefix+Alt+H/L for tab
moves if Ctrl+Shift collapses to Ctrl. For the built-in SSH transport,
`herdr --remote HOST` uses local keys by default. The server runs status
commands and needs its own helper files. Use `--remote-keybindings server`
to prefer the server's keymap.

## Codex integration

Codex loads hooks on the machine running Codex. The dotfiles Codex template
disables the three Claude Code Companion lifecycle hooks inside Codex. It
leaves Rex registration to the native integration in `~/.codex/hooks.json`.
Herdr's agent reporting and the Codex completion notification are separate.
Use `/hooks` to inspect the active list on each host.

In this checkout, mise can mistake the copy of `.config/mise/config.toml`
for a project override and block Node in non-interactive shells. If the home
config already supplies those tools, run
`mise trust --ignore "$PWD/.config/mise/config.toml"` from the dotfiles root
on that machine. This ignores mise project configuration for this checkout.
Undo with `mise trust --untrust "$PWD/.config/mise/config.toml"`.

## Verification and rollback

Run `herdr-app status`, `herdr-app check ~/.config/herdr-app/mods/everbar`,
`herdr-app shot /tmp/everblush.png` and `herdr server reload-config`.
Expect an empty App errors array and no TUI diagnostics. In each App layout,
split a disposable tab twice. Cmd+W should leave two panes, then one,
then close just that tab. Switch tabs, enter copy mode and cancel.
In a Neovim vsplit with a Herdr
pane to the left, Ctrl+H moves first within Neovim and then into Herdr.

For rollback switch to main with `herdr-app do layout.switch '{"name":"main"}'`.
Restore keys.json and the previous typography in settings.json from the
herdr-app/ backup and config.toml from the herdr/ backup, then reload the
server. Remove the installed site/plugin/herdr-navigation.lua if no longer
used. The personal layout JSON and SVG files, theme, mod and shell helpers
can then be removed independently. If the installer set font smoothing,
run `defaults delete dev.herdr.app AppleFontSmoothing` and reopen the App
to restore the macOS default.

[Keyboard](https://herdr.dev/tui/docs/keyboard/) ·
[Configuration](https://herdr.dev/tui/docs/configuration/) ·
[Remote](https://herdr.dev/tui/docs/persistence-remote/)
