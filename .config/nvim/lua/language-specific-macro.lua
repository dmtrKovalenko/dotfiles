local macros = {
  typescriptreact = {
    {
      desc = "Wraps string under cursor with clsx and spreads down className",
      binding = "<F1>",
      keys = 'ysa"{ysi{(itwMerge<Esc>l%i,className<Esc><cmd>Format<cr>',
    },
    {
      desc = "Wraps string under cursor with clsx and spreads down className",
      binding = "<F2>",
      keys = 'ysa"{ysi{(itwJoin<Esc>l%i,className<Esc><cmd>Format<cr>',
    },
    {
      desc = "Remove all unused",
      binding = "<F6>",
      keys = "<cmd>TSToolsRemoveUnused<cr>",
    },
    {
      desc = "Fix all eslint errors",
      binding = "<F7>",
      keys = "<cmd>EslintFixAll<cr>",
    },
  },
  typescript = {
    {
      desc = "Remove all unused",
      binding = "<F6>",
      keys = "<cmd>TSToolsRemoveUnused<cr>",
    },
    {
      desc = "Fix all eslint errors",
      binding = "<F7>",
      keys = "<cmd>EslintFixAll<cr>",
    },
  },
  fugitive = {
    {
      binding = "spu",
      desc = "Push stack",
      keys = "<cmd>terminal fish --command 'git spr update'<cr>",
      remap = true,
    },
    {
      binding = "sps",
      desc = "stack status",
      keys = function()
        if vim.api.nvim_win_get_width(0) > 100 then
          vim.cmd "rightbelow vsplit | terminal fish --command 'git spr status'"
        else
          vim.cmd "rightbelow split | terminal fish --command 'git spr status'"
        end
      end,
      remap = true,
    },
    {
      binding = "gap",
      desc = "Amend lateest commit and force push",
      keys = "<cmd>terminal fish --command 'git commit --amend --no-edit && git push --force-with-lease'<cr><C-w>k",
    },
    {
      binding = "sap",
      desc = "Amend all staged files and and push stack using spr",
      keys = "<cmd>terminal fish --command 'git commit --amend --no-edit && git spr update'<cr><C-w>k",
    },
    {
      binding = "ls",
      desc = "last command status",
      keys = "<cmd>Gedit! -<cr><C-w>k",
    },
    {
      binding = "<leader>p",
      desc = "FUS-RO-DAH",
      keys = "<cmd>Git! push<cr><C-w>k",
    },
    {
      binding = "grim",
      desc = "Rebase interactive",
      keys = "<cmd>Git rebase --interactive<cr>",
      remap = true,
    },
  },
  rust = {
    {
      desc = "Wrap the thing in Some(_)",
      binding = "<F1>",
      mode = "x",
      keys = "S)iSome<Esc>",
    },
    {
      binding = "<F49>",
      mode = "v",
      keys = "S>iOption<Esc>",
    },
    {
      binding = "<F49>",
      mode = "n",
      keys = "ysiw>iOption<Esc>",
    },
    {
      binding = "<F50>",
      mode = "v",
      keys = "S>iResult<Esc>",
    },
    {
      binding = "<F50>",
      mode = "n",
      keys = "ysiw>iOption<Esc>",
    },
    {
      binding = "<F1>",
      mode = "n",
      keys = "ysiw)iSome<Esc>",
    },
    {
      binding = "<F1>",
      mode = "i",
      keys = "Some()<Left>",
    },

    {
      desc = "Wrap the thing in Ok(_)",
      binding = "<F2>",
      mode = "x",
      keys = "S)iOk<Esc>",
    },
    {
      binding = "<F2>",
      mode = "n",
      keys = "ysiw)iOk<Esc>",
    },
    {
      binding = "<F2>",
      mode = "i",
      keys = "Ok()<Left>",
    },
    {
      binding = "<S-F2>",
      mode = "x",
      keys = "S>iResult<Esc>",
    },
  },

}

return {
  setupMacro = function()
    for filetype, bindings in pairs(macros) do
      vim.api.nvim_create_autocmd("FileType", {
        pattern = filetype,
        callback = function()
          print("Setting " .. #bindings .. " local macros for " .. filetype)
          for _, macro in ipairs(bindings) do
            vim.keymap.set(
              macro.mode or "n",
              macro.binding,
              macro.keys,
              { desc = macro.desc, remap = true, buffer = true }
            )
          end
        end,
      })
    end
  end,
}
