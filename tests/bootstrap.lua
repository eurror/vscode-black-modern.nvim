local root = vim.fn.fnamemodify(debug.getinfo(1, 'S').source:sub(2), ':p:h:h')
vim.opt.rtp:prepend(root)
package.path = ('%s/tests/?.lua;%s'):format(root, package.path)
vim.fn.chdir(root)
return root
