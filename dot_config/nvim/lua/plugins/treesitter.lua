local function expand_scope()
  local lines = math.abs(vim.fn.line("v") - vim.fn.line(".")) + 1
  Snacks.scope.textobject({ min_size = lines + 1 })
end

local function attach(event)
  local lang = vim.treesitter.language.get_lang(event.match)
  if not lang or not vim.treesitter.language.add(lang) then return end
  if vim.treesitter.query.get(lang, "highlights") then
    vim.treesitter.start(event.buf, lang)
  end

  local opts = { buffer = event.buf }
  vim.keymap.set({ "n", "x" }, "<S-l>", function() vim.treesitter.select("parent") end, opts)
  vim.keymap.set("x", "<S-h>", function() vim.treesitter.select("child") end, opts)
  vim.keymap.set("x", "grc", expand_scope, opts)

  if not vim.treesitter.query.get(lang, "textobjects") then return end
  local select = require("nvim-treesitter-textobjects.select").select_textobject
  local objects = {
    af = "@function.outer", ["if"] = "@function.inner",
    ac = "@class.outer", ic = "@class.inner",
    aa = "@parameter.outer", ia = "@parameter.inner",
  }
  for key, capture in pairs(objects) do
    vim.keymap.set({ "x", "o" }, key, function() select(capture) end, opts)
  end
  vim.keymap.set({ "x", "o" }, "as", function() select("@local.scope", "locals") end, opts)
end

return {
  {
    "anomalyco/blood",
    lazy = false,
    config = function(plugin)
      vim.opt.rtp:append(plugin.dir .. "/editors/nvim")
      vim.cmd("runtime! ftdetect/blood.lua")
    end,
  },
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    lazy = false,
    build = ":TSUpdate",
    dependencies = {
      "IndianBoy42/tree-sitter-just",
      {
        "nvim-treesitter/nvim-treesitter-textobjects",
        branch = "main",
        opts = {
          select = {
            lookahead = true,
            selection_modes = { ["@class.outer"] = "<c-v>" },
            include_surrounding_whitespace = true,
          },
        },
      },
    },
    config = function()
      vim.api.nvim_create_autocmd("User", {
        pattern = "TSUpdate",
        callback = function()
          require("nvim-treesitter.parsers").blood = {
            install_info = { url = "https://github.com/anomalyco/tree-sitter-blood" },
          }
        end,
      })
      require("nvim-treesitter").install({ "lua", "vim", "rust", "javascript", "blood" })
      vim.api.nvim_create_autocmd("FileType", { callback = attach })
    end,
  },
}
