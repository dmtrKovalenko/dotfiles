local M = {}
local servers = {}
local pending = {}

local function start_servers(bufnr)
  if vim.bo[bufnr].filetype == "rust" then
    require("rustaceanvim.lsp").start(bufnr)
    return true
  end

  local found = false
  for _, name in ipairs(servers) do
    local config = vim.lsp.config[name]
    if config and vim.tbl_contains(config.filetypes or {}, vim.bo[bufnr].filetype) then
      config = vim.deepcopy(config)
      if type(config.cmd) == "function" or (config.cmd and vim.fn.executable(config.cmd[1]) == 1) then
        found = true
        local function start(root)
          if not vim.api.nvim_buf_is_valid(bufnr) then
            return
          end
          config.root_dir = root
          vim.lsp.start(config, { bufnr = bufnr, reuse_client = config.reuse_client })
        end
        if type(config.root_dir) == "function" then
          config.root_dir(bufnr, vim.schedule_wrap(start))
        else
          start(config.root_dir or vim.fs.root(bufnr, config.root_markers or { ".git" }))
        end
      end
    end
  end
  if vim.fn.fnamemodify(vim.api.nvim_buf_get_name(bufnr), ":t") == "Cargo.toml" then
    require("crates.lsp").start_server()
    found = true
  end
  return found
end

function M.run(action, method)
  local bufnr = vim.api.nvim_get_current_buf()
  if vim.bo[bufnr].buftype ~= "" then
    return
  end
  local clients = vim.lsp.get_clients { bufnr = bufnr, method = method }
  if #clients > 0 then
    pending[bufnr] = nil
    if action then
      action()
    else
      vim.notify "LSP is ready for this buffer"
    end
    return
  end

  local already_starting = pending[bufnr] ~= nil
  local request = { cursor = vim.api.nvim_win_get_cursor(0), win = vim.api.nvim_get_current_win() }
  pending[bufnr] = request
  if not already_starting and not start_servers(bufnr) then
    pending[bufnr] = nil
    vim.notify("No installed LSP is configured for " .. vim.bo[bufnr].filetype, vim.log.levels.WARN)
    return
  end

  vim.notify "Starting LSP…"
  local deadline = vim.uv.hrtime() + 30e9
  local function finish()
    if pending[bufnr] ~= request then
      return
    end
    if not vim.api.nvim_buf_is_valid(bufnr) then
      pending[bufnr] = nil
      return
    end
    if #vim.lsp.get_clients { bufnr = bufnr, method = method } > 0 then
      pending[bufnr] = nil
      if not action then
        vim.notify "LSP is ready for this buffer"
      elseif
        vim.api.nvim_get_current_win() == request.win
        and vim.api.nvim_get_current_buf() == bufnr
        and vim.deep_equal(vim.api.nvim_win_get_cursor(0), request.cursor)
      then
        action()
      else
        vim.notify "LSP is ready. Repeat the shortcut at the current location."
      end
    elseif vim.uv.hrtime() >= deadline then
      pending[bufnr] = nil
      vim.notify("LSP did not become ready. See :checkhealth vim.lsp", vim.log.levels.WARN)
    else
      vim.defer_fn(finish, 100)
    end
  end
  vim.defer_fn(finish, 100)
end

function M.setup(names)
  servers = names
  local function map(keys, action, description, method, modes)
    vim.keymap.set(modes or "n", keys, function()
      M.run(action, method)
    end, { desc = "LSP: " .. description, silent = true })
  end
  local function hover()
    if vim.bo.filetype == "rust" then
      vim.cmd.RustLsp { "hover", "actions" }
    else
      vim.lsp.buf.hover()
    end
  end
  local function code_action()
    require("tiny-code-action").code_action {}
  end
  local function references()
    Snacks.picker.lsp_references()
  end
  local function implementations()
    Snacks.picker.lsp_implementations()
  end
  local function type_definitions()
    Snacks.picker.lsp_type_definitions()
  end
  local function symbols()
    Snacks.picker.lsp_symbols()
  end

  map("<leader>l", nil, "Start for this buffer")
  map("<D-i>", hover, "Hover", "textDocument/hover")
  map("K", hover, "Hover", "textDocument/hover")
  map("<D-.>", code_action, "Code action", "textDocument/codeAction")
  map("gra", code_action, "Code action", "textDocument/codeAction", { "n", "x" })
  map("<D-r>", vim.lsp.buf.rename, "Rename", "textDocument/rename")
  map("grn", vim.lsp.buf.rename, "Rename", "textDocument/rename")
  map("gd", vim.lsp.buf.definition, "Definition", "textDocument/definition")
  map("gD", vim.lsp.buf.definition, "Definition", "textDocument/definition")
  map("gi", implementations, "Implementations", "textDocument/implementation")
  map("gri", implementations, "Implementations", "textDocument/implementation")
  map("gr", references, "References", "textDocument/references")
  map("grr", references, "References", "textDocument/references")
  map("<A-t>", type_definitions, "Type definitions", "textDocument/typeDefinition")
  map("grt", type_definitions, "Type definitions", "textDocument/typeDefinition")
  map("<D-u>", vim.lsp.buf.signature_help, "Signature", "textDocument/signatureHelp")
  map("<C-s>", vim.lsp.buf.signature_help, "Signature", "textDocument/signatureHelp", "i")
  map("<leader>ss", symbols, "Symbols", "textDocument/documentSymbol")
  map("gO", symbols, "Symbols", "textDocument/documentSymbol")
  map("<D-l>", function()
    Snacks.picker.lsp_workspace_symbols()
  end, "Workspace symbols", "workspace/symbol")
  map("<leader>lh", function()
    local filter = { bufnr = vim.api.nvim_get_current_buf() }
    vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled(filter), filter)
  end, "Toggle inlay hints", "textDocument/inlayHint")
  map("<leader>li", function()
    vim.cmd "checkhealth vim.lsp"
  end, "Info")
  vim.keymap.set("n", "<leader>lr", function()
    local clients = vim.lsp.get_clients { bufnr = 0 }
    if #clients == 0 then
      M.run()
    else
      for _, client in ipairs(clients) do
        vim.cmd.lsp { "restart", client.name }
      end
    end
  end, { desc = "LSP: Restart for this buffer", silent = true })
end

return M
