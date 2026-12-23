-- What the parts of the Gen 3 screen share: the open list, the ALL BOXES view
-- and the WHAT'S NEW page. The functions other files put here (openView,
-- viewInput, resumeView, openNews) are the ones called before their file loads.
return function()
  return {
    list = nil,      -- "menu" | "theme" | "wallpaper" | "skin" | "pointer"
                     -- | "tools" | "presets" | "preset" | "living" | "message"
    cursor = nil,    -- the row of that list
    before = nil,    -- the skin or pointer to put back on B
    wpBefore = nil,  -- the box's wallpaper to put back on B
    quiet = nil,     -- a preview change: no fade, nothing for the cart to animate
    theme = nil,     -- the theme whose wallpapers are listed

    preset = nil,    -- the preset whose list is open
    message = nil,   -- what a box tool answered

    view = nil,      -- ALL BOXES: { page, box, slot, hand = { mon, origin }, ... }
                     -- many = { [box * 100 + slot] = true } while MOVE MANY is on
    resume = nil,    -- the view, set aside while one box's menu is open
    autoView = nil,  -- FULL SCREEN: open ALL BOXES as soon as the PC is ready
    game = nil,      -- the live game, as render.hud last saw it

    newsPage = nil,  -- WHAT'S NEW: the page on screen
  }
end
