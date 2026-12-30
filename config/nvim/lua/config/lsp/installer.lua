local M = {}

-- Files that Copilot must never see: it can send text of open files to GitHub.
local secret_files = {
  "^%.env", "^%.dev%.vars", "%.pem$", "%.key$", "^id_", "^credentials", "^%.netrc$", "^%.npmrc$",
}

local function is_secret(path)
  local name = vim.fs.basename(path)
  for _, pattern in ipairs(secret_files) do
    if name:match(pattern) then return true end
  end
  return false
end

-- Not a normal language server: it only feeds cursortab.nvim.
local function setup_copilot()
  vim.lsp.config("copilot", {
    -- Without a call to on_dir, the server does not attach to the buffer.
    root_dir = function(bufnr, on_dir)
      local path = vim.api.nvim_buf_get_name(bufnr)
      if path == "" or is_secret(path) then return end
      on_dir(vim.fs.root(bufnr, ".git") or vim.fs.dirname(path))
    end,
  })
end

function M.setup(opts)
  local lsp_zero = require('lsp-zero')
  lsp_zero.on_attach(function(client, bufnr)
    -- Copilot attaches to every file and has no hover, definitions etc.
    if client.name == "copilot" then return end

    -- Custom leader-based bindings (more discoverable than default gr* mappings)
    vim.keymap.set('n', '<leader>ca', vim.lsp.buf.code_action, {buffer = bufnr, desc = "Code actions"})
    vim.keymap.set('n', '<leader>cL', vim.lsp.codelens.run, {buffer = bufnr, desc = "CodeLens action"})
    vim.keymap.set('n', '<leader>cr', vim.lsp.buf.rename, {buffer = bufnr, desc = "Rename"})
    vim.keymap.set('n', '<leader>cf', function() vim.lsp.buf.format({async = true}) end, {buffer = bufnr, desc = "Format file"})

    -- Override default 'grr' with Telescope for better UX
    vim.keymap.set('n', 'gr', '<cmd>Telescope lsp_references<cr>', {buffer = bufnr, desc = "References"})

    -- Signature help (if not using lsp_signature.nvim auto-popup)
    vim.keymap.set('n', 'gs', vim.lsp.buf.signature_help, {buffer = bufnr, desc = "Signature help"})

    -- Type definition (no default binding)
    vim.keymap.set('n', 'go', vim.lsp.buf.type_definition, {buffer = bufnr, desc = "Type definition"})

    -- Enable inlay hints if supported (nvim 0.10+)
    if client.server_capabilities.inlayHintProvider then
      vim.lsp.inlay_hint.enable(true, { bufnr = bufnr })
    end

    -- Enable default keybindings: K, gd, gD, gra, grn, grr (overridden above), gri, gO, [d, ]d
    lsp_zero.default_keymaps({buffer = bufnr})
  end)

  require('mason').setup({})
  setup_copilot()

  require('mason-lspconfig').setup({
    ensure_installed = {
      -- Core development
      "ts_ls",           -- TypeScript/JavaScript
      "lua_ls",          -- Lua
      "vimls",           -- VimScript
      "elixirls",        -- Elixir (needs elixir/erlang on PATH to run)

      -- Shell/IaC
      "bashls",          -- Bash
      "terraformls",     -- Terraform

      -- Data formats
      "jsonls",          -- JSON
      "yamlls",          -- YAML

      -- Documentation
      "marksman",        -- Markdown

      -- Next edit completion (cursortab.nvim)
      "copilot",
    },
    handlers = {
      function(server_name)
        require('lspconfig')[server_name].setup({})
      end,
      -- Has only the vim.lsp.config form, not the lspconfig[name].setup one.
      ["copilot"] = function() vim.lsp.enable("copilot") end,
      -- TypeScript/JavaScript: complete a called function with its argument
      -- placeholders (foo(arg1, arg2), tab through them). Needs snippet-capable
      -- capabilities so tsserver actually returns the call as a snippet.
      ["ts_ls"] = function()
        require('lspconfig').ts_ls.setup({
          capabilities = require('cmp_nvim_lsp').default_capabilities(),
          settings = {
            completions = {
              completeFunctionCalls = true,
            },
          },
        })
      end,
    },
  })

end

return M
