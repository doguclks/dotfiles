local opts = { noremap = true, silent = true }

vim.api.nvim_set_keymap('n', '<leader>hh', '<cmd>noh<CR>', opts)
vim.api.nvim_set_keymap('n', '<leader>x', '<cmd>Ex<CR>', opts)
vim.api.nvim_set_keymap('n', '<leader>ed', '<cmd>e ++ff=dos<CR>', opts)
vim.api.nvim_set_keymap('n', '<leader>oc', '<cmd>tabnew ~/AppData/Local/nvim<CR>', opts)

-- Sistem Panosuna Kopyalama (Space + c + c)
-- Normal modda geçerli satırı, Görsel (Visual) modda seçili metni kopyalar
vim.keymap.set('n', '<leader>cc', '"+yy', { noremap = true, silent = true, desc = "Clipboard: Satırı panoya kopyala" })
vim.keymap.set({ 'v', 'x' }, '<leader>cc', '"+y', { noremap = true, silent = true, desc = "Clipboard: Seçimi panoya kopyala" })
