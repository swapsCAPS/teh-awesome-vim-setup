-- Ctrl+h/j/k/l moves between Neovim splits and, at the edge, hands off to the
-- terminal's panes. The terminal side lives in dotfiles:
--   Rex:   .config/rex/init.lua passes the keys through when nvim is in front
--   Kitty: kitty.conf passes the keys through when the IS_VIM user var is set

local function kitty(args)
  return vim.system(vim.list_extend({ "kitten", "@" }, args))
end

local terminal
if vim.env.REX_BLOCK and vim.fn.executable("rex") == 1 then
  terminal = {
    dirs = { h = "left", j = "down", k = "up", l = "right" },
    focus = function(dir)
      vim.system({ "rex", "api", "call", "-s", vim.env.REX_BLOCK,
        "session.focus_direction", vim.json.encode({ direction = dir }) })
    end,
  }
elseif vim.env.KITTY_WINDOW_ID and vim.fn.executable("kitten") == 1 then
  terminal = {
    dirs = { h = "left", j = "bottom", k = "top", l = "right" },
    focus = function(dir)
      kitty({ "focus-window", "--match", "neighbor:" .. dir })
    end,
  }

  local function is_vim(value)
    return kitty({ "set-user-vars", "IS_VIM=" .. value })
  end
  is_vim("true")
  local group = vim.api.nvim_create_augroup("kitty_navigation", {})
  vim.api.nvim_create_autocmd({ "VimLeavePre", "VimSuspend" }, {
    group = group,
    callback = function() is_vim("false"):wait() end, -- must land before nvim lets go
  })
  vim.api.nvim_create_autocmd("VimResume", { group = group, callback = function() is_vim("true") end })
end

for _, key in ipairs({ "h", "j", "k", "l" }) do
  vim.keymap.set({ "n", "t" }, "<C-" .. key .. ">", function()
    local win = vim.api.nvim_get_current_win()
    vim.cmd.wincmd(key)
    if terminal and vim.api.nvim_get_current_win() == win then
      terminal.focus(terminal.dirs[key])
    end
  end, { silent = true, desc = "Navigate split/pane " .. key })
end
