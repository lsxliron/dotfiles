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
    require("rex-navigator").setup({
      mappings = true,
      wrap = false,
      terminal = true,
    })
  end,
}
