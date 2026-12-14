local M = {}

local nls = require "null-ls"
local nls_utils = require "null-ls.utils"
local b = nls.builtins

-- Register a source only when its program is installed (on PATH or by Mason),
-- so a missing tool stays quiet instead of erroring on every buffer.
local function when_installed(cmd, source)
  return source.with {
    condition = function()
      return vim.fn.executable(cmd) == 1
    end,
  }
end

local sources = {
  -- formatting
  when_installed("prettierd", b.formatting.prettierd),
  when_installed("shfmt", b.formatting.shfmt),

  -- diagnostics
  when_installed("write-good", b.diagnostics.write_good),
  when_installed("terraform", b.diagnostics.terraform_validate),
  b.diagnostics.todo_comments,
  b.diagnostics.trail_space,

  -- code actions
  b.code_actions.gitsigns,
  b.code_actions.refactoring,

  -- hover
  b.hover.dictionary,

  -- git
  b.code_actions.gitrebase,
}

function M.setup(opts)
  nls.setup {
    debug = false,
    debounce = 150,
    -- save_after_format = false,
    sources = sources,
    on_attach = opts.on_attach,
    root_dir = nls_utils.root_pattern ".git",
  }
end

return M
