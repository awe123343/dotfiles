-- Preserve the existing tmux/Rex maps everywhere outside Herdr.
local pane, terminal = vim.env.HERDR_PANE_ID, vim.env.HC_TERMINAL_ID
if vim.env.TMUX or not vim.system or not (pane or (terminal and vim.fn.executable("herdr-app") == 1)) then return end

for key, direction in pairs({ h = "left", j = "down", k = "up", l = "right" }) do
  vim.keymap.set("n", "<C-" .. key .. ">", function()
    local win = vim.api.nvim_get_current_win()
    vim.cmd.wincmd(key)
    if vim.api.nvim_get_current_win() ~= win then return end

    if pane then
      vim.system({ vim.env.HERDR_BIN_PATH or "herdr", "pane", "focus", "--pane", pane, "--direction", direction })
    else
      -- Only the App showing this exact local terminal should move focus.
      vim.system({ "herdr-app", "do", "everbar.edge-" .. direction .. "-" .. terminal })
    end
  end, { desc = "Navigate Neovim or Herdr " .. direction })
end
