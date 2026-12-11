return {
  "baggiponte/rex-navigator.nvim",
  main = "rex-navigator",
  lazy = false,
  opts = {},
  init = function()
    -- Newer Rex builds export only REX_BLOCK, but the plugin requires REX_SESSION
    -- to hand off to Rex at an editor edge. Rex accepts a block ID wherever a
    -- session is expected, so fall back to it.
    if (vim.env.REX_SESSION == nil or vim.env.REX_SESSION == "") and (vim.env.REX_BLOCK or "") ~= "" then
      vim.env.REX_SESSION = vim.env.REX_BLOCK
    end
  end,
  config = function(_, opts)
    local nav = require("rex-navigator")
    nav.setup({
      mappings = true,
      wrap = false,
      terminal = true,
    })

    -- At a Neovim edge, hand off through the `smart_focus` action in
    -- ~/.config/rex/navigate.lua, which can also reach floating panes.
    local directions = { h = "left", j = "down", k = "up", l = "right" }
    nav.navigate = function(key)
      if vim.fn.getcmdwintype() ~= "" then
        return false
      end
      local win = vim.api.nvim_get_current_win()
      vim.cmd.wincmd(key)
      if vim.api.nvim_get_current_win() ~= win or (vim.env.REX_BLOCK or "") == "" then
        return true
      end
      vim.system({
        nav.executable(),
        "--autostart=false",
        "do",
        "-b",
        vim.env.REX_BLOCK,
        "smart_focus",
        "direction=" .. directions[key],
        "wrap=false",
      }, { text = true }, function(result)
        if result.code ~= 0 then
          vim.schedule(function()
            vim.notify("rex navigation: " .. (result.stderr or ""), vim.log.levels.WARN)
          end)
        end
      end)
      return true
    end
  end,
}
