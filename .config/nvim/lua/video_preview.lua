-- Intercept the read: neither Neovim nor Snacks needs to decode the video.
local extensions = { "mp4", "mov", "m4v", "avi", "mkv", "webm", "mpg", "mpeg" }
local api = vim.api

local function show(e)
  local buf = e.buf
  local path = api.nvim_buf_get_name(buf)
  local bo = vim.bo[buf]
  bo.buftype = "nowrite"
  bo.bufhidden = "wipe"
  bo.swapfile = false
  bo.undofile = false
  bo.modeline = false
  bo.filetype = "video_preview"
  bo.modifiable = true
  api.nvim_buf_set_lines(buf, 0, -1, false, {
    "  Enter  Quick Look    y  Copy path    o  Open in player    q  Back",
    "",
    vim.fn.strtrans(path),
  })
  bo.modified = false
  bo.modifiable = false

  local function preview()
    vim.fn.jobstart({ "/usr/bin/qlmanage", "-p", path }, { detach = true })
  end
  local function map(key, action)
    vim.keymap.set("n", key, action, { buffer = buf, nowait = true })
  end
  map("<CR>", preview)
  map("y", function()
    vim.fn.setreg("+", path, "v")
    vim.notify("Copied video path")
  end)
  map("o", function()
    vim.fn.jobstart({ "/usr/bin/open", path }, { detach = true })
  end)
  map("q", function()
    Snacks.bufdelete(buf)
  end)

  -- Don't pop up a player for files loaded in the background.
  api.nvim_create_autocmd("BufWinEnter", { buffer = buf, once = true, callback = preview })
end

return function(formats)
  if vim.fn.has("mac") == 0 then
    return formats
  end
  local patterns = vim.tbl_map(function(ext)
    return "*." .. ext:gsub("%a", function(c) return "[" .. c .. c:upper() .. "]" end)
  end, extensions)
  api.nvim_create_autocmd("BufReadCmd", {
    group = api.nvim_create_augroup("VideoPreview", { clear = true }),
    pattern = patterns,
    callback = show,
  })
  -- Keep all other Snacks formats, including images and PDFs.
  return vim.tbl_filter(function(ext) return not vim.tbl_contains(extensions, ext:lower()) end, formats)
end
