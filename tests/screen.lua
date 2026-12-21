--- Minimal msgpack-RPC client that embeds a child Neovim with an attached UI and keeps
--- its screen (text and RGB attributes) up to date from `redraw` events.
local uv = vim.uv or vim.loop
local mpack = vim.mpack

---@class Screen.Cell
---@field text string
---@field attrs table `foreground`, `background`, `bold`, ... as sent to UIs.

---@class Screen
---@field rows Screen.Cell[][] 1-based rows and columns.
---@field private session any
---@field private pack fun(value: any): string
---@field private stdin uv.uv_pipe_t
---@field private stdout uv.uv_pipe_t
---@field private process uv.uv_process_t
---@field private attrs table<integer, table>
local Screen = {}
Screen.__index = Screen

local EXT = {}
for code = 0, 2 do
  EXT[code] = function(_, data)
    return mpack.decode(data)
  end
end

---@param width integer
---@param height integer
---@return Screen
function Screen.new(width, height)
  local self = setmetatable({
    width = width,
    height = height,
    rows = {},
    attrs = { [0] = {} },
    session = mpack.Session({ unpack = mpack.Unpacker({ ext = EXT }) }),
    pack = mpack.Packer(),
  }, Screen)
  self.stdin = assert(uv.new_pipe(false))
  self.stdout = assert(uv.new_pipe(false))
  ---@diagnostic disable-next-line: missing-fields
  self.process = assert(uv.spawn(vim.v.progpath, {
    args = { '--embed', '--clean', '-n', '--cmd', 'set rtp^=' .. vim.fn.getcwd() },
    stdio = { self.stdin, self.stdout, nil },
  }, function() end))
  self.stdout:read_start(function(_, data)
    if data then
      self:receive(data)
    end
  end)
  self:clear()
  self:request('nvim_ui_attach', width, height, { ext_linegrid = true, rgb = true })
  return self
end

---@private
function Screen:clear()
  for row = 1, self.height do
    self.rows[row] = {}
    for col = 1, self.width do
      self.rows[row][col] = { text = ' ', attrs = self.attrs[0] }
    end
  end
end

--- Feeds bytes read from the child's stdout to the RPC session.
---@param data string
function Screen:receive(data)
  local pos, len = 1, #data
  while pos <= len do
    local kind, id_or_cb, method_or_error, args_or_result
    kind, id_or_cb, method_or_error, args_or_result, pos = self.session:receive(data, pos)
    if kind == 'notification' and method_or_error == 'redraw' then
      for _, event in ipairs(args_or_result) do
        self:handle(event[1], vim.list_slice(event, 2))
      end
    elseif kind == 'response' then
      id_or_cb(method_or_error, args_or_result)
    end
  end
end

---@private
function Screen:handle(name, batches)
  for _, args in ipairs(batches) do
    if name == 'hl_attr_define' then
      self.attrs[args[1]] = args[2]
    elseif name == 'grid_resize' then
      self.width, self.height = args[2], args[3]
      self:clear()
    elseif name == 'grid_clear' then
      self:clear()
    elseif name == 'grid_line' then
      local row, col, attr = args[2] + 1, args[3] + 1, 0
      for _, cell in ipairs(args[4]) do
        attr = cell[2] or attr
        for _ = 1, cell[3] or 1 do
          if self.rows[row] and self.rows[row][col] then
            self.rows[row][col] = { text = cell[1], attrs = self.attrs[attr] or {} }
          end
          col = col + 1
        end
      end
    elseif name == 'grid_scroll' then
      local top, bot, left, right, rows = args[2] + 1, args[3], args[4] + 1, args[5], args[6]
      local from, to, step = top, bot - rows, 1
      if rows < 0 then
        from, to, step = bot, top - rows, -1
      end
      for row = from, to, step do
        for col = left, right do
          self.rows[row][col] = self.rows[row + rows][col]
        end
      end
    end
  end
end

--- Synchronous RPC request to the child.
function Screen:request(method, ...)
  local done, err, result = false, nil, nil
  local header = self.session:request(function(e, r)
    done, err, result = true, e, r
  end)
  self.stdin:write(header .. self.pack(method) .. self.pack({ ... }))
  assert(vim.wait(20000, function()
    return done
  end, 1), 'timeout waiting for ' .. method)
  if err ~= nil and err ~= mpack.NIL then
    error(vim.inspect(err), 2)
  end
  return result ~= mpack.NIL and result or nil
end

--- Runs Lua in the child; `...` is available as varargs.
function Screen:lua(code, ...)
  return self:request('nvim_exec_lua', code, { ... })
end

---@param row integer 0-based screen row.
---@param col integer 0-based screen column.
---@return Screen.Cell
function Screen:cell(row, col)
  return self.rows[row + 1][col + 1]
end

---@param row integer 0-based screen row.
---@return string
function Screen:line(row)
  local parts = {}
  for _, cell in ipairs(self.rows[row + 1]) do
    parts[#parts + 1] = cell.text
  end
  return table.concat(parts)
end

function Screen:close()
  self.stdin:write(self.session:notify() .. self.pack('nvim_command') .. self.pack({ 'qall!' }))
  self.stdout:read_stop()
  self.process:kill('sigterm')
  for _, handle in ipairs({ self.stdin, self.stdout, self.process }) do
    if not handle:is_closing() then
      handle:close()
    end
  end
end

return Screen
