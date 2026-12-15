local M = {}
local uv = vim.uv or vim.loop

local function palette()
  local opts = require("cyberdream.config").options
  local variant = opts.variant == "auto" and vim.o.background or opts.variant
  local palettes = require "cyberdream.colors"
  local base = palettes[variant] or palettes.default
  local colors = vim.deepcopy(require("cyberdream.util").apply_saturation(base, opts.saturation))
  local overrides = opts.colors or {}
  local common = vim.deepcopy(overrides)
  for _, name in ipairs { "dark", "light", "muted", "auto", "default" } do
    common[name] = nil
  end
  local lookup = variant
  if variant == "dark" or variant == "default" then
    lookup = overrides.dark and "dark" or "default"
  end
  colors = vim.tbl_deep_extend("force", colors, common, overrides[lookup] or {})
  return colors, opts.transparent
end

local function theme_lines()
  local c, transparent = palette()
  local blend = require("cyberdream.util").blend
  local background = transparent and "reset" or c.bg
  local fields = {
    { "accent", c.blue },
    { "panel_bg", background },
    { "sidebar_bg", background },
    { "active_row_bg", blend(c.bg_highlight, c.bg_alt, 0.35) },
    { "selection_bg", c.bg_highlight },
    { "surface0", c.bg_alt },
    { "surface1", c.bg_highlight },
    { "surface_dim", c.bg == "NONE" and c.bg_alt or c.bg },
    { "overlay0", blend(c.grey, c.fg, 0.82) },
    { "overlay1", blend(c.fg, c.grey, 0.35) },
    { "text", c.fg },
    { "subtext0", blend(c.fg, c.grey, 0.65) },
    { "mauve", blend(c.grey, c.fg, 0.82) }, -- Focused branch labels match unfocused labels.
    { "green", c.green },
    { "yellow", c.orange }, -- Herdr uses this token for working threads.
    { "red", c.red },
    { "blue", c.blue },
    { "teal", c.cyan },
    { "peach", c.orange },
  }
  local lines = {
    "[theme]",
    "# Cyberdream: synced from cyberdream.nvim and your Neovim theme options.",
    "# Readable neutral labels, muted details, and Cyberdream accents.",
    "# Synced on ColorScheme; run :HerdrCyberdreamSync to refresh manually.",
    'name = "terminal" # Fallback only; the custom palette below defines the theme.',
    "auto_switch = false",
    "",
    "[theme.custom]",
  }
  for _, field in ipairs(fields) do
    local color = field[2] == "NONE" and "reset" or field[2]
    assert(
      type(color) == "string" and (color == "reset" or color:match "^#%x%x%x%x%x%x$"),
      "Invalid Cyberdream color for " .. field[1]
    )
    table.insert(lines, field[1] .. ' = "' .. color .. '"')
  end
  table.insert(lines, "")
  return lines
end

local function warn(message)
  local function show_warning()
    vim.notify("Herdr Cyberdream: " .. message, vim.log.levels.WARN)
  end
  vim.schedule(show_warning)
end

local function reload_finished(result)
  if result.code ~= 0 then
    warn "colors were saved; reload Herdr's config to apply them."
  end
end

function M.sync(options)
  options = options or {}
  local directory = (vim.env.XDG_CONFIG_HOME or (vim.env.HOME .. "/.config")) .. "/herdr"
  local path = options.path or (directory .. "/config.toml")
  if vim.fn.filereadable(path) == 0 then
    return false -- Installing Neovim alone must not configure Herdr.
  end
  local original = vim.fn.readfile(path)
  local section, selected_theme
  for _, line in ipairs(original) do
    section = line:match "^%s*%[([^%]]+)%]" or section
    if section == "theme" then
      selected_theme = line:match '^%s*name%s*=%s*"([^"]+)"' or selected_theme
    end
  end
  if not options.force and selected_theme ~= "terminal" then
    return false -- Respect a different theme selected in Herdr.
  end
  local output, inserted = {}, false
  section = nil
  for _, line in ipairs(original) do
    section = line:match "^%s*%[([^%]]+)%]" or section
    local is_theme = section == "theme" or (section and section:match "^theme%.")
    if is_theme then
      if not inserted then
        vim.list_extend(output, theme_lines())
        inserted = true
      end
    else
      table.insert(output, line)
    end
  end
  if not inserted then
    table.insert(output, "")
    vim.list_extend(output, theme_lines())
  end
  if vim.deep_equal(original, output) then
    return false
  end
  local temporary = path .. ".cyberdream-" .. vim.fn.getpid()
  local mode = assert(uv.fs_stat(path)).mode % 512
  assert(vim.fn.writefile(output, temporary) == 0, "Cannot write " .. temporary)
  assert(uv.fs_chmod(temporary, mode))
  if not vim.deep_equal(original, vim.fn.readfile(path)) then
    uv.fs_unlink(temporary)
    error "Config changed during sync; retry :HerdrCyberdreamSync"
  end
  local renamed, reason = uv.fs_rename(temporary, path)
  if not renamed then
    uv.fs_unlink(temporary)
    error(reason)
  end
  local socket = vim.env.HERDR_SOCKET_PATH or (directory .. "/herdr.sock")
  local herdr = vim.fn.exepath "herdr"
  if options.reload ~= false and herdr ~= "" and uv.fs_stat(socket) then
    vim.system({ herdr, "server", "reload-config" }, { text = true, timeout = 3000 }, reload_finished)
  end
  return true
end

local function sync_theme()
  local ok, reason = pcall(M.sync)
  if not ok then
    warn(tostring(reason))
  end
end

local function sync_manually()
  local ok, changed = pcall(M.sync, { force = true })
  if not ok then
    warn(tostring(changed))
  elseif changed then
    vim.notify "Updated Herdr's Cyberdream theme."
  end
end

function M.setup()
  local group = vim.api.nvim_create_augroup("HerdrCyberdreamSync", { clear = true })
  vim.api.nvim_create_autocmd("ColorScheme", {
    group = group,
    pattern = "cyberdream*",
    callback = sync_theme,
  })
  vim.api.nvim_create_user_command("HerdrCyberdreamSync", sync_manually, { force = true })
end

return M
