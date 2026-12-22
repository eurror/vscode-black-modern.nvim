local Color = require('black-modern.color')
local Commands = require('black-modern.commands')
local Config = require('black-modern.config')

return {
  {
    'gradient sampling rounds like the IntelliJ renderer',
    function()
      assert(Color.sample({ 0x000000, 0xFFFFFF }, 0.5) == 0x808080)
      assert(Color.sample({ 0xFF0000, 0x00FF00, 0x0000FF }, 0.5) == 0x00FF00)
      assert(Color.sample({ 0xFF0000, 0x00FF00, 0x0000FF }, 1) == 0x0000FF)
    end,
  },
  {
    'hue shift rotates saturated colors and keeps grays',
    function()
      assert(Color.shift_hue(0xFF0000, 120) == 0x00FF00)
      assert(Color.shift_hue(0xFF0000, -120) == 0x0000FF)
      assert(Color.shift_hue(0xC9CDD1, 45) == 0xC9CDD1)
    end,
  },
  {
    'config clamps numbers and rejects wrong types',
    function()
      local effects = Config.new({
        effects = { glow_radius = 100, glow_opacity = 'x', hue_shift = -500, gradient_steps = 1.7, glow = 1 },
      }).effects
      assert(effects.glow_radius == 24)
      assert(effects.glow_opacity == 60)
      assert(effects.hue_shift == -180)
      assert(effects.gradient_steps == 2)
      assert(effects.glow == false)
    end,
  },
  {
    'config falls back to default effects when they are not a table',
    function()
      assert(vim.deep_equal(Config.new({ effects = true }), Config.new()))
    end,
  },
  {
    'command completion ignores modifiers and earlier commands',
    function()
      local function expect(expected, lead, line)
        local actual = Commands.complete(lead, line)
        assert(vim.deep_equal(expected, actual), ('%s: %s'):format(line, vim.inspect(actual)))
      end
      expect({ 'toggle' }, 't', 'BlackModern t')
      expect({ 'disable', 'enable', 'preset', 'toggle' }, '', 'BlackModern ')
      expect({ 'glow', 'gradient' }, 'g', 'BlackModern toggle g')
      expect({ 'glow', 'gradient' }, 'g', 'silent BlackModern toggle g')
      expect({ 'pine' }, 'p', 'BlackModern toggle | BlackModern preset p')
      expect({}, '', 'BlackModern toggle glow ')
    end,
  },
}
