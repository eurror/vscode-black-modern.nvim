local IDLE_MS = 10

---@class BlackModern.PrefetchRequest
---@field state BlackModern.BufferState
---@field toprow integer
---@field botrow integer

---@class BlackModern.Prefetcher
---@field private timer uv.uv_timer_t
---@field private requests table<integer, BlackModern.PrefetchRequest>
local Prefetcher = {}
Prefetcher.__index = Prefetcher

---@return BlackModern.Prefetcher
function Prefetcher.new()
  return setmetatable({ timer = assert(vim.uv.new_timer()), requests = {} }, Prefetcher)
end

---@param win integer
---@param state BlackModern.BufferState
---@param toprow integer
---@param botrow integer
function Prefetcher:request(win, state, toprow, botrow)
  self.requests[win] = { state = state, toprow = toprow, botrow = botrow }
  self.timer:start(
    IDLE_MS,
    0,
    vim.schedule_wrap(function()
      self:flush()
    end)
  )
end

---@private
function Prefetcher:flush()
  local requests = self.requests
  self.requests = {}
  for _, request in pairs(requests) do
    request.state:prefetch(request.toprow, request.botrow)
  end
end

return Prefetcher
