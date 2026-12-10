local lsp_group = vim.api.nvim_create_augroup("NvimNewLsp", { clear = true })

vim.diagnostic.config({
  severity_sort = true,
  float = { border = "rounded" },
})

-- Nvim's default gr* maps are global. While they exist, the buffer-local gr below waits
-- for 'timeoutlen' before it runs.
for _, lhs in ipairs({ "grr", "gri", "gra", "grn", "grt", "grx" }) do
  pcall(vim.keymap.del, "n", lhs)
end

local function jump_diagnostic(count)
  vim.diagnostic.jump({
    count = count,
    on_jump = function(_, bufnr)
      vim.diagnostic.open_float({ bufnr = bufnr, scope = "cursor", focus = false })
    end,
  })
end

vim.api.nvim_create_autocmd("LspAttach", {
  group = lsp_group,
  callback = function(ev)
    local client = assert(vim.lsp.get_client_by_id(ev.data.client_id))

    local map = function(lhs, rhs, desc)
      vim.keymap.set("n", lhs, rhs, { buf = ev.buf, desc = desc })
    end

    map("K", vim.lsp.buf.hover, "Hover")
    map("gd", vim.lsp.buf.definition, "Goto Definition")
    map("gD", vim.lsp.buf.declaration, "Goto Declaration")
    map("go", vim.lsp.buf.type_definition, "Goto Type Definition")
    map("gs", vim.lsp.buf.signature_help, "Signature Help")
    map("gh", vim.diagnostic.open_float, "Line Diagnostics")
    map("<leader>lr", vim.lsp.buf.rename, "Rename")
    map("<leader>lf", function()
      local ok, conform = pcall(require, "conform")
      if ok then
        conform.format({ async = true, lsp_format = "fallback" })
      else
        vim.lsp.buf.format({ async = true })
      end
    end, "Format")
    map("<leader>la", vim.lsp.buf.code_action, "Code Action")
    map("<leader>lk", function() jump_diagnostic(-1) end, "Prev Diagnostic")
    map("<leader>lj", function() jump_diagnostic(1) end, "Next Diagnostic")

    local snacks = require("snacks")
    map("gr", function() snacks.picker.lsp_references() end, "References")
    map("gi", function() snacks.picker.lsp_implementations() end, "Implementations")
    map("<leader>ls", function() snacks.picker.lsp_workspace_symbols() end, "Workspace Symbols")

    if client:supports_method("textDocument/completion") then
      vim.lsp.completion.enable(true, client.id, ev.buf, { autotrigger = true })
    end
  end,
})

local web = { "typescript", "typescriptreact", "javascript", "javascriptreact" }
local servers = {
  {
    name = "ts_ls",
    bin = "typescript-language-server",
    ft = web,
    hint = "npm i -g typescript-language-server typescript",
  },
  {
    name = "eslint",
    bin = "vscode-eslint-language-server",
    ft = web,
    hint = "npm i -g vscode-langservers-extracted",
  },
  {
    name = "tailwindcss",
    bin = "tailwindcss-language-server",
    ft = vim.list_extend({ "html", "css" }, web),
    hint = "npm i -g @tailwindcss/language-server",
  },
  {
    name = "helm_ls",
    bin = "helm_ls",
    ft = { "helm", "yaml.helm-values" },
    hint = "https://github.com/mrjosh/helm-ls",
  },
  { name = "zls", bin = "zls", ft = "zig", hint = "brew install zig zls" },
}

-- Enable a server only if its binary is installed. Otherwise say how to install it, once,
-- the first time a file it would have handled is opened.
for _, server in ipairs(servers) do
  if vim.fn.executable(server.bin) == 1 then
    vim.lsp.enable(server.name)
  else
    vim.api.nvim_create_autocmd("FileType", {
      group = lsp_group,
      pattern = server.ft,
      once = true,
      callback = function()
        vim.notify(
          server.bin .. " not found in PATH.\n" .. server.hint,
          vim.log.levels.WARN,
          { title = "nvim-lspconfig" }
        )
      end,
    })
  end
end

-- Only where the sqrl repo is checked out (not in most smv machines)
local sqrl_repo = vim.fn.expand("~/dev/datasqrl/sqrl")
if vim.uv.fs_stat(sqrl_repo .. "/sqrl-nvim-plugin") then
  vim.opt.runtimepath:append(sqrl_repo .. "/sqrl-nvim-plugin")
  require("sqrl").setup({ jar = sqrl_repo .. "/sqrl-cli/target/sqrl-cli.jar" })
end
