if vim.g.loaded_black_modern then
  return
end
vim.g.loaded_black_modern = true

vim.api.nvim_create_user_command('BlackModern', function(cmd)
  local ok, err = pcall(require('black-modern.commands').run, cmd.fargs)
  if not ok then
    vim.notify(tostring(err), vim.log.levels.ERROR)
  end
end, {
  nargs = '+',
  bar = true,
  desc = 'VSCode Black Modern: toggle effects or pick a Christmas Night preset',
  complete = function(arg_lead, line)
    return require('black-modern.commands').complete(arg_lead, line)
  end,
})
