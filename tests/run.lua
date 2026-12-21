--- Test runner: `nvim --headless --clean -l tests/run.lua [filter]`.
--- Each `tests/*_spec.lua` returns a list of `{ name, fn }` cases.
local root = vim.fn.fnamemodify(debug.getinfo(1, 'S').source:sub(2), ':p:h:h')
vim.opt.rtp:prepend(root)
package.path = ('%s/tests/?.lua;%s'):format(root, package.path)
vim.fn.chdir(root)

local filter = arg[1]
local passed, failed = 0, 0
for _, file in ipairs(vim.fn.globpath(root .. '/tests', '*_spec.lua', false, true)) do
  local spec = vim.fn.fnamemodify(file, ':t:r')
  for _, case in ipairs(dofile(file)) do
    local name = ('%s: %s'):format(spec, case[1])
    if not filter or name:find(filter, 1, true) then
      local ok, err = xpcall(case[2], debug.traceback)
      if ok then
        passed = passed + 1
        io.stdout:write('ok   ', name, '\n')
      else
        failed = failed + 1
        io.stdout:write('FAIL ', name, '\n', tostring(err), '\n')
      end
    end
  end
end
io.stdout:write(('\n%d passed, %d failed\n'):format(passed, failed))
os.exit(failed == 0 and 0 or 1)
