import { View, div, svg } from "gpui-kit";
import { h_flex } from "gpui-base";
import {
  checking,
  exec,
  focused,
  nextCommand,
  notify,
  openOverlay,
  panes,
  run,
  settings,
  shared,
  spaces,
  theme,
  window,
} from "herdr";

const directions = { h: "left", j: "down", k: "up", l: "right" };
const controls = { left: "h", down: "j", up: "k", right: "l", last: "\\" };
const passThrough = /^(g?\.?(view|l?n?vim?x?|fzf)(diff)?(-wrapped)?|neovim|ssh|mosh(-client)?|tmux|herdr)$/i;
const shifted = {
  "-": "_",
  "=": "+",
  5: "%",
  7: "&",
  4: "$",
  9: "(",
  0: ")",
  "'": '"',
  ",": "<",
  ".": ">",
  "/": "?",
  ";": ":",
  "[": "{",
  "]": "}",
};
const clip = (s, n) =>
  Array.from(s).length > n
    ? Array.from(s)
        .slice(0, n - 1)
        .join("") + "…"
    : s;
const pad = (n) => String(n).padStart(2, "0");
const batteryIcon = "󰁹";

function pill(icon, label, color, bg, t, numeric = false) {
  // Match tmux's rounded separator and two icon cells on Ghostty's 8 px grid.
  const badge = h_flex().items_center().h(20).pl(8).rounded_l(10).bg(color);
  if (numeric) badge.pr(8).text_color(t.background);
  else {
    // Symbols Nerd Font's battery needs a larger em to reach the same 12 px ink height.
    badge.w(24).font_family("Symbols Nerd Font").text_size(icon === batteryIcon ? 14.25 : 13).text_color("#0c1012");
  }
  return h_flex()
    .items_center()
    .flex_none()
    .child(badge.child(icon))
    .child(h_flex().items_center().h(20).px(8).rounded_r(10).bg(bg).text_color(t.foreground).child(label));
}

export default class Everbar extends View {
  init(_, cx) {
    this.handle = cx.focus_handle();
    this.width = 900;
    this.history = {};
    if (checking()) return;
    cx.spawn(async (cx) => {
      for (;;) {
        const command = await nextCommand();
        const edge = /^edge-(left|right|up|down)-(.+)$/.exec(command);
        if (edge) {
          if (focused()?.terminal === edge[2]) run("pane.go", { direction: edge[1] });
          continue;
        }
        // Layout bindings run before GPUI's on_key_down, even inside a chord.
        if (this.mode && this.handle.is_focused() && (controls[command] || command === "prefix")) {
          this.key({ key: controls[command] || "b", modifiers: { control: true } }, cx);
        } else if (command === "prefix") {
          this.mode = "prefix";
          this.owner = focused()?.pane;
          this.handle.focus();
        } else if (controls[command]) {
          const pane = panes().find((p) => p.focused);
          if (!pane?.terminal) continue;
          const { key, name } = pane.program;
          if (passThrough.test(key) || passThrough.test(name)) {
            run("terminal.send_key", { keys: "ctrl-" + controls[command] });
          } else if (command === "last") this.back("pane");
          else run("pane.go", { direction: command });
        }
        cx.notify();
      }
    });
    cx.timer.every(10000, (cx) => {
      if (window()?.visible) this.refresh(cx);
    });
  }

  refresh(cx) {
    const active = spaces().find((s) => s.active);
    if (!active || this.pending || !window()?.visible) return;
    const on = active.machine;
    this.pending = true;
    cx.spawn(async (cx) => {
      try {
        const result = await exec("sh", ["-c", 'sh "$HOME/.config/herdr/metrics.sh"'], { on, timeout: 4000 });
        this.metrics = result.stdout.trim().split("|");
      } catch {
        this.metrics = [];
      }
      this.machine = on;
      this.pending = false;
      cx.notify();
    });
  }

  back(kind) {
    const id = this.history[kind]?.previous;
    if (!id) return;
    if (kind === "pane") {
      if (panes().some((p) => p.pane === id)) run("pane.focus", { pane: id });
    } else if (kind === "tab") {
      if (spaces().some((s) => s.active && s.tabs.some((t) => t.id === id))) run("tab.select", { id });
    } else if (spaces().some((s) => s.id === id)) run("space.select", { id });
  }

  key(e, cx) {
    if (!this.mode) return;

    const { shift, control, alt } = e.modifiers;
    const k = shift ? (shifted[e.key] ?? e.key.toUpperCase()) : e.key;
    const f = focused();
    const end = () => {
      this.mode = null;
      if (f?.pane) run("pane.focus", { pane: f.pane });
      cx.notify();
    };
    if (this.mode === "copy") {
      const direction = {
        ...directions,
        left: "left",
        right: "right",
        up: "up",
        down: "down",
        H: "line_start",
        L: "line_end",
        0: "line_start",
        $: "line_end",
        g: "home",
        G: "end",
        pageup: "page_up",
        pagedown: "page_down",
      }[k];
      if (direction) run("terminal.adjust_selection", { direction });
      else if (k === "v" && f?.selection) run("terminal.select", { at: f.selection.end });
      else if (k === "escape" || k === "q" || k === "enter" || k === "y") {
        if (k === "enter" || k === "y") run("terminal.copy");
        run("terminal.clear_selection");
        end();
      }
      return;
    }
    if (f?.terminal && !control && (k === "enter" || k === "[")) {
      this.mode = "copy";
      run("terminal.select");
      cx.notify();
      return;
    }
    end();
    if (control) {
      if (k === "b" || k === "k") run("terminal.send_key", { keys: k === "b" ? "ctrl-b" : "ctrl-l" });
      if (k === "h" || k === "l") run(k === "h" ? "tab.prev" : "tab.next");
      if (k === "H" || k === "L") run("tab.move", { by: k === "H" ? -1 : 1 });
      if (k === "c") run("space.new");
      if (k === "f") run("mod.open", { name: "picker" });
      if (["left", "right", "up", "down"].includes(k)) run("pane.resize", { direction: k, px: 16 });
      return;
    }
    if (/^[1-9]$/.test(k)) return run("tab.select", { index: Number(k) });
    if (alt && (k === "h" || k === "l")) return run("tab.move", { by: k === "h" ? -1 : 1 });
    if (directions[k]) return run("pane.go", { direction: directions[k] });
    if (directions[k.toLowerCase()])
      return run("pane.resize", { direction: directions[k.toLowerCase()], px: 32 });
    if (["left", "right", "up", "down"].includes(k))
      return run(alt ? "pane.swap" : "pane.go", { direction: k });
    if (k === "tab" || k === "TAB") return this.back(shift ? "space" : "tab");
    if (k === ";") return this.back("pane");
    if (["o", "<", ">", "{", "}"].includes(k)) {
      const list = panes().filter((p) => p.tab === f?.tab);
      if (list.length < 2) return;
      const i = list.findIndex((p) => p.focused);
      const next = list[(i + (k === "<" || k === "{" ? -1 : 1) + list.length) % list.length];
      return k === "o" ? run("pane.focus", { pane: next.pane }) : run("pane.swap", { target: next.pane });
    }
    if (f?.pane && (k === "x" || k === "&")) {
      const tab = k === "&";
      return openOverlay({
        mod: "confirm",
        kind: "dialog",
        width: 380,
        height: 150,
        props: {
          title: tab ? "Close tab?" : "Close pane?",
          detail: "Running processes will end.",
          command: tab
            ? { name: "tab.close", args: { id: f.tab, confirmed: true } }
            : { name: "pane.close", args: { pane: f.pane } },
        },
      });
    }
    const compact = shared("layout") === "everblush-terminal";
    if (k === "?")
      return notify({
        title: compact ? "Ctrl+B  ·  Everblush Terminal" : "Ctrl+B  ·  Everblush",
        body: "- _ split   hjkl focus   HJKL resize   Ctrl+H/L tabs   Tab back   Enter copy   w picker   B switch layout   : palette",
        timeout: 8000,
      });
    if (k === "B") return run("layout.switch", { name: compact ? "everblush" : "everblush-terminal" });
    if (["w", "s", "g", "q", "'"].includes(k) || (compact && k === "b")) return run("mod.open", { name: "picker" });
    if (k === "b") return run("layout.toggle", { id: "sidebar" });
    if (k === "-" || k === '"') return run("pane.split", { direction: "down" });
    if (["_", "%", "v"].includes(k)) return run("pane.split", { direction: "right" });
    const action = {
      c: "tab.new",
      ",": "tab.rename",
      n: "tab.next",
      backspace: "tab.prev",
      z: "pane.zoom",
      "+": "pane.zoom",
      T: "pane.rename",
      $: "space.rename",
      "(": "space.prev",
      ")": "space.next",
      p: "terminal.paste",
      "]": "terminal.paste",
      y: "terminal.copy",
      d: "app.hide",
      C: "app.settings",
      ":": "app.palette",
      O: "agent.next",
    }[k];
    if (action) run(action);
  }

  render(cx) {
    const t = theme(),
      space = spaces().find((s) => s.active),
      f = focused();
    const all = panes(),
      pane = all.find((p) => p.focused);
    // A click or a different pane must cancel a pending chord.
    if (this.mode && (this.owner !== f?.pane || !this.handle.is_focused())) this.mode = null;
    for (const kind of ["space", "tab", "pane"]) {
      const id = f?.[kind],
        last = this.history[kind]?.id;
      if (id && last !== id) this.history[kind] = { id, previous: last };
    }
    if (space && this.machine !== space.machine && !checking()) this.refresh(cx);
    // Let the same translucent window background show between the pills and the terminal.
    const root = h_flex()
      .id("everbar")
      .size_full()
      .px(8)
      .pb(8)
      .gap(5)
      .items_center()
      .font_family("JetBrains Mono")
      .text_size(13)
      .track_focus(this.handle)
      .on_key_down((e, cx) => {
        if (this.mode) {
          cx.stop_propagation();
          this.key(e, cx);
        }
      })
      .on_size_change((size, cx) => {
        this.width = size.width / settings().zoom;
        cx.notify();
      });
    if (!space) return root;
    const active = space.tabs.find((tab) => tab.active);
    const [cpu, battery] = this.machine === space.machine ? (this.metrics ?? []) : [];
    const date = new Date();
    const time = pad(date.getHours()) + ":" + pad(date.getMinutes());
    const day = date.getFullYear() + "-" + pad(date.getMonth() + 1) + "-" + pad(date.getDate());
    const modules = [];
    let statusWidth = 0;
    const add = (min, icon, label, color, picker = false) => {
      if (!label || this.width < min) return;
      const width = 47 + Array.from(label).reduce((n, c) => n + (c.charCodeAt(0) < 128 ? 8 : 16), 0);
      if (statusWidth + width > this.width - 170 && !this.mode) return;
      statusWidth += width;
      modules.push(
        pill(icon, label, color, t.surface, t).when(picker, (el) =>
          el.id("ever-space").cursor_pointer().tooltip("Switch space or tab").on_click(() => run("mod.open", { name: "picker" })),
        ),
      );
    };
    add(740, "", clip(f?.cwd?.split("/").pop() || "/", 15), "#f5c2e7");
    add(650, "", clip(pane?.program?.name || pane?.mod || "", 12), t.ansi1);
    add(850, "", cpu && cpu + "%", Number(cpu) >= 80 ? t.ansi1 : t.ansi3);
    add(this.mode ? 0 : 430, "", this.mode || clip(space.name, 15), this.mode ? t.ansi1 : t.ansi2, !this.mode);
    add(930, batteryIcon, battery && battery + "%", t.ansi5);
    add(550, "󰃰", this.width >= 1030 ? day + " " + time : time, t.ansi4);
    // Keep the active tab visible even when only a few labels fit.
    const dashboard = shared("layout") === "everblush";
    const available = this.width - statusWidth - 16 - (dashboard ? 54 : 27);
    const count = Math.max(1, Math.floor(available / 165));
    const start = Math.max(0, Math.min(space.tabs.length - count, (active?.index || 1) - Math.ceil(count / 2)));
    const tabs = space.tabs.slice(start, start + count).map((tab) => {
      const p = tab.active ? pane : all.find((p) => p.tab === tab.id);
      const label = tab.named ? tab.name : p?.program?.name || p?.mod || "shell";
      const color = tab.active ? t.accent : t.ansi4;
      return pill(
        String(tab.index),
        clip(label, 12) + (tab.zoomed ? " Z" : ""),
        color,
        tab.active ? t.raised : t.surface,
        t,
        true,
      )
        .id("ever-" + tab.id)
        .relative()
        .cursor_pointer()
        .tooltip(label)
        .hover((s) => s.opacity(0.8))
        .on_click(() => run("tab.select", { id: tab.id }))
        .on_mouse_down("right", () =>
          openOverlay({ mod: "menu", kind: "popup", width: 200, props: { tab: "tab", target: { id: tab.id, space: space.id } } }),
        )
        .when(["working", "blocked", "done"].includes(tab.status), (el) =>
          el.child(div().absolute().right(0).top(0).size(8).rounded_full().border_1().border_color(t.chrome).bg(t[tab.status])),
        );
    });
    const button = (icon, title, action) =>
      h_flex()
        .id("ever-" + icon)
        .size(22)
        .flex_none()
        .items_center()
        .justify_center()
        .rounded_full()
        .text_color(t.muted)
        .cursor_pointer()
        .hover((s) => s.bg(t.hover).text_color(t.foreground))
        .tooltip(title)
        .on_click(action)
        .child(svg(`mods/workspace-chrome/${icon}.svg`).size(14));
    return root
      .child(h_flex().flex_initial().min_w(0).gap(5).overflow_hidden().children(tabs))
      .child(button("plus", "New tab", () => run("tab.new", { space: space.id })))
      .when(dashboard, (el) =>
        el.child(button("layers", "Toggle toolbar with Files and Changes", () => run("layout.toggle", { id: "tabs" }))),
      )
      .child(div().flex_1())
      .children(modules);
  }
}
