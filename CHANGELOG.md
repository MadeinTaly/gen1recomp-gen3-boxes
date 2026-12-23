# Changelog

## 1.28.0-beta.1 -- see more, move more

A prerelease: the test suite covers all of it, nobody has played it yet. Keep a
copy of your save before turning on what moves Pokemon. The Update button does
not offer it: Launcher, MODS, this mod's row, Versions.

What moves Pokemon is off until you turn it on in START, MODS, Gen 3 Box,
OPTIONS. Everything new has its own switch there.

- Every game: a Pokemon in hand is no longer lost or doubled when the box screen
  closes on its own, a save is loaded, or the game goes back to the title.
- Ruby, Sapphire, Emerald, FireRed and LeafGreen: the game does not save while
  ALL BOXES has a Pokemon in hand, since that save would be without it.
- Gold: B with the last Pokemon able to fight in hand no longer boxes it.
- FIND MARK stops on a marked Egg.

On Red, Blue, Yellow and Gold, in the BOX MENU:

- COMPARE (on): two Pokemon side by side, with level, types and stats.
- BOX INFO (on): slots used, species and the lowest, average and highest level.
- FIND, DUPLICATES (FIND DUPLICATES, on): the species you have more than once.
- PARTY PRESETS (off): six parties to save and call back from the boxes.
- MOVE MANY is now off by default. If you use it, turn it on in the options.

On Ruby, Sapphire, Emerald, FireRed and LeafGreen:

- SHOW IV/EV (on): the IVs and EVs of the Pokemon under the cursor.
- BOX TOOLS in the box menu, once one of these is on:
  - MOVE MANY (off): in ALL BOXES, tick Pokemon in any box and move them all to
    another. Needs FULL SCREEN.
  - PARTY PRESETS (off): as above.
  - LIVING DEX (off): every boxed Pokemon on the slot of its National number, the
    missing ones left empty. Asks first, and has UNDO.
- All of these move everybody or nobody: no room, one missing or a MAIL in the
  way, and the boxes stay as they were.

## 1.27.10 -- nothing lost in hand

- Gold: the last Pokemon that can still fight can no longer be put in a box
  beside an Egg or fainted Pokemon, as Gold's own PC refuses.
- Gold: BOX HEALS refills PP the way the game does, PP Up bonus included.
- A Pokemon carried when the screen is closed by anything other than B goes
  back where it came from instead of leaving the save.
- Ruby, Sapphire, Emerald, FireRed and LeafGreen: an Egg dropped in a box no
  longer plays the cry of what will hatch from it.
- Same games: no BOXES row on the START menu in the Safari Zone, the Union Room,
  link rooms or the Battle Frontier, where the game allows no PC.
- Same games: closing ALL BOXES with a Pokemon in hand and nowhere to put it
  keeps the screen open instead of dropping the Pokemon.

## 1.27.9 -- no ball designs

- The POKE BALL, ULTRA BALL and MASTER BALL skins and the ball pointer are
  gone. A save that had one of them shows the ORIGINAL skin or the hand.

## 1.27.8 -- no support link

- The support link is gone from the mod's details and from the README.
  Nothing else changes.

## 1.27.7 -- the box menu stays in full screen

- On Ruby, Sapphire, Emerald, FireRed and LeafGreen a box's menu opened from
  ALL BOXES (WALLPAPER, SKIN, POINTER) opens over the boxes instead of dropping
  back to the small screen, and the previews show on the boxes as you scroll.

## 1.27.6 -- swipes are quiet

- On Ruby, Sapphire, Emerald, FireRed and LeafGreen a box changed by a swipe,
  on the cart's screen or a page of ALL BOXES, no longer plays the button's
  click. The buttons and L/R still do.

## 1.27.5 -- scrolling with a finger

Everything the keys or the wheel scroll, a finger scrolls too.

- On Ruby, Sapphire, Emerald, FireRed and LeafGreen, ALL BOXES turns its page
  with a swipe on either axis, starting anywhere but on a Pokemon, which a
  drag still picks up. A Pokemon carried onto a PAGE button goes to the next
  page, so it can be dragged to a box that is not on screen.
- On the cart's own screen a swipe changes box, and the box menu, SKIN,
  POINTER and the wallpaper lists scroll row by row with their live previews.
  Letting go of a drag is no longer a tap on whatever was under the finger.
- On Red, Blue, Yellow and Gold a drag on an open popup (the wallpaper chooser,
  the marks, WHAT'S NEW) goes to the popup. It used to change the box behind.

## 1.27.4 -- FULL SCREEN means full screen on Gen 3 too

- On Ruby, Sapphire and Emerald, FULL SCREEN (on by default) now does what
  it does on Gen 1 and 2: the PC opens straight into ALL BOXES, after WHAT'S
  NEW when there is one, and on the party row for DEPOSIT POKeMON. CLOSE
  BOX and B close the PC through the cart's own CLOSE BOX, instead of
  dropping back to the small screen. A box's name still opens its box menu
  and comes back to the full screen. FULL SCREEN off keeps the cart's
  screen, as before.
- The ALL BOXES title line is no longer cut short ("B: BA"): the cart's
  printer stopped at 240 pixels, the line now gets its real width.
- WHAT'S NEW says so.

## 1.27.3 -- the card plays its Pokemon, and the new skins fit

- On Emerald, the PKMN DATA card in ALL BOXES plays the Pokemon's own front
  animation each time a new one lands in it -- Pikachu's yellow flash, the
  two-frame poses -- through the cart's mon_anim, as the summary screen
  does. Without the cart's animation data (FireRed, LeafGreen) the picture
  stands still, as before.
- The ten skins added in 1.27.2 no longer show a black strip down the left
  of the side panel: each piece is now cut by what was actually drawn and
  fitted to the panel's shape.
- On those skins the card's name, level and item were printed on the
  card's thick frame; the card's text is now drawn further in, by however
  much each skin's frame needs.

## 1.27.3 -- the card plays the Pokemon's own animation

- On Emerald, the PKMN DATA card in ALL BOXES plays the Pokemon's own front
  animation each time a new one lands in it -- Pikachu's yellow flash, the
  two-frame poses -- through the cart's mon_anim, as the summary screen
  does. Where the cart has no animation data (FireRed, LeafGreen) the
  picture stands still, as before.

## 1.27.2 -- ALL BOXES grows up, and ten more skins

On Ruby, Sapphire and Emerald:

- SELECT is the cart's again: it no longer opens ALL BOXES, which opens from
  its row in the box menu.
- ALL BOXES shows the party as a row over the boxes (PARTY POKeMON or
  START), and Pokemon move between party and boxes there through the cart's
  own pick-up and place, so its rules hold: the last Pokemon of the party
  stays, mail stays out of the boxes on Ruby and Sapphire.
- Drag a Pokemon with a finger to move it; let go off a slot and it goes
  back. A tap still picks up and puts down.
- A box's name in ALL BOXES opens that box's menu (WALLPAPER, SKIN,
  POINTER, NAME where the cart has it); the view comes back after.
- The title strip says what A does where the cursor is, and each box's name
  carries its fill count. Zoom and the party row are remembered.
- The WALLPAPER picker previews: the box wears the theme or wallpaper under
  the cursor as you scroll, A keeps it, B puts the old one back.
- Ten more skins: GAME BOY, POKE BALL, ULTRA BALL, MASTER BALL, TEAM MAGMA,
  TEAM AQUA, FOREST, OCEAN, SAKURA, CYBER.
- A skin no longer recolours the Pokemon in the party drawer: the drawer's
  own textures are recoloured instead. The backdrop under a mod skin drifts
  at a third of the speed.
- WHAT'S NEW is updated for all of the above.

## 1.27.1 -- Gen 3 on a par with Gen 1 and 2

- On Ruby, Sapphire and Emerald, the Gen 1/2 options that mean something on
  the cart's PC, with the same names and defaults: OPEN FROM (a BOXES row on
  the START menu, START+PC by default), BOX HEALS (off by default; closing
  the PC rests everything in storage through the cart's own
  Storage.fullHealMon), FULL SCREEN (ALL BOXES, on), TOUCH (taps and the
  wheel, on) and PLACE CRY (on). Every Gen 3 feature can now be turned off.
- Gen 3 gets its own WHAT'S NEW: once per version, the first time the PC
  opens after an update or an install, five pages on ALL BOXES, SKIN and
  POINTER, the wallpaper themes, touch and the options. A turns the page, B
  closes; WHAT'S NEW in the box menu opens it again. It keeps its own "seen"
  mark, apart from the Gen 1/2 one.
- The README's opening says what the mod does on Gen 3.

## 1.27.1 -- Gen 3 gets its own WHAT'S NEW

- On Ruby, Sapphire and Emerald, a WHAT'S NEW window on the cart's PC: once
  per version, the first time the PC opens after an update or an install,
  five pages on ALL BOXES, SKIN and POINTER, the wallpaper themes, touch and
  the options. A on, B closes, a tap turns the page; WHAT'S NEW in the box
  menu opens it again. It keeps its own "seen" mark, apart from the Gen 1/2
  one, so neither generation marks the other's read.
- The README's opening says what the mod does on Gen 3.

## 1.27.0 -- the Gen 3 PC: all boxes, wallpapers, skins, pointers, touch

The first release that loads on Gen 3 (it shipped first as 1.27.0-beta.1).
Verified in game on Emerald (0.3.97); Ruby, Sapphire, FireRed and LeafGreen
are untested.

On a Gen 3 boot the mod replaces nothing: the cart's own storage screen
stays, and gains:

- The WALLPAPER picker is the cart's two steps again, a theme and then a
  wallpaper, with every wallpaper in a theme: the cart's SCENERY 1, 2, 3,
  ETC and FRIENDS first (named from the ROM), then NATURE, FOOD, ADVENTURE
  and RETRO. B in a theme goes back to the themes.
- Eighteen wallpapers after the sixteen originals (and FRIENDS, once
  Walda's phrase is solved): PIZZA, WATERFALL, STEAMPUNK, SAKURA NIGHT,
  VAPORWAVE, MOON POND, SPACE, CANDY, AUTUMN, HALLOWEEN, AURORA, TEMPLE,
  ARCADE, LIBRARY, SUSHI, SKY KINGDOM, FOCACCIA and PESTO. Each keeps the
  original 160x144 shape, so the box name and the 6x5 grid sit where they
  always do. EXTRA WALLPAPERS in the mod options (on by default) hides them.
- Skins for the box screen: ORIGINAL, MINIMAL, MINIMAL DARK, NIGHT and
  YOLO FLUO. A skin brings its own side panel and backdrop and recolours the
  cart's buttons, party drawer and PKMN DATA bar at draw time.
- Twenty pointers beside the cart's hand, all pointing down.
- POINTER SHADOW: SOFT (half strength, the default), ORIGINAL or OFF.
- SKIN and POINTER in the box menu (the one with WALLPAPER), with a live
  preview; B puts back what was there. Both are also mod options.
- ALL BOXES: every box on one screen, as many as the window holds, in pages.
  It is laid out from the window itself, so a phone held upright gets a
  column-wise grid that fills the screen (six boxes on 540x960) and a
  desktop gets a wide one. The skin's own frame runs round the edge, and big
  PAGE and CLOSE buttons sit along the bottom; the engine's on-screen pad is
  hidden while the view is up and comes back as it was. Above the boxes, a
  PKMN DATA card, centred: the cart's screen with the front picture, then
  name, gender and level, item and markings of the Pokemon in hand or under
  the cursor. PKMN DATA CARD in the mod options (on by default) hides it, and
  the boxes take its room. Along the bottom, the
  cart's own PARTY POKeMON and CLOSE BOX between the PAGE arrows; PARTY
  opens the party drawer on the cart's screen. The wheel, or a two-finger
  pinch, zooms: each step halves the boxes shown, down to one, and zoomed in
  the cells show each Pokemon's front picture instead of its icon. The
  backdrop's pattern grows with the boxes.
- Touch: a tap is the cart's own A on what was tapped -- a slot, the box
  name, the arrows, PARTY POKeMON, CLOSE BOX, a party slot or a menu row.
  The mouse wheel changes box, or scrolls an open list.
- The wallpaper choice is saved with the box. A save opened without the mod
  shows the last original wallpaper instead.
- Gen 3 has no hook for any of this, so the mod patches the box screen and
  its chrome (pc_chrome / box_storage_ui) in a few named places; touch and
  wheel go through the official input.pointer and input.wheel hooks. An
  engine update that renames those functions can break this part.

## 1.26.1 -- proper trees for FOREST and SAKURA

- Redraw FOREST and SAKURA trees with asymmetric foliage clusters, layered
  light and shade, tapered branching trunks and visible roots. Preserve the
  stream, lake reflections, falling petals and existing palette choices.
- Keep third-party artwork unchanged.
- Fix moonlight, reflections and foreground accents in the reversed NIGHT
  palettes of FOREST and SAKURA.
- Rasterize the trees in pixel rows so concave foliage and roots render
  correctly with LÖVE's convex-only polygon drawing. Reuse the silhouettes
  instead of recalculating their pixel rows every frame.

## 1.26.0 -- sixteen scenes redrawn, and 90S gets PRISM

- Repaint all sixteen GEN3 BOX scenes with layered pixel art: a forest stream,
  crystal cave and waterfall, ringed planet, snowy village, moonlit lake and
  more. Weather, reflections, fish, petals, trains and circuit charges share
  a seamless 1920-tick animation cycle. Give CAVE, CITY and CASTLE stronger
  base palettes; authored variants keep their existing IDs. Third-party
  artwork is unchanged. Rebuild the original 90S entry as a bold Memphis
  pattern, with six colour palettes plus MONO, and add a distinct PRISM
  composition in five colours. Its entries are GEN3 PRISM, GEN3 PRISM MINT,
  GEN3 PRISM BLUE, GEN3 PRISM SUN and GEN3 PRISM ROSE. All twelve choices stay
  in the 90S category; the first five artist positions keep old saves working.
- Separate the snow village's houses and roofs instead of overlapping wide
  buildings at a fixed spacing.
- Preview FAVOURITE using its actual scene and artist, including the palette
  settings that keep Pokemon coloured. Changing only the artist now replaces
  the chooser instructions with the artist's name.
- Restore the caller's canvas and transforms when wallpaper rendering fails,
  including BIG's nested scale and a failed canvas composite.

## 1.25.0 -- the contest goes first, and WHAT'S NEW stops lying

WHAT'S NEW opens once more for everyone, because three of its eight pages had
gone wrong and the one that mattered most was the one nobody reached.

- **The contest is the first thing it says now**, over three pages: what you
  get (your name in the menu next to your art), what to draw, and how to
  enter. It used to be page eight of eight -- the header of that panel says
  pages are "ordered by how hard the thing is to reach", and by that measure
  the contest was ranked as the hardest thing in the mod. A month on, nobody
  had entered.
- **The contest page asked for the wrong art.** "320x144, four colours,
  looping left to right" is what the first round wanted; CONTEST.md has asked
  for 144 pixels tall, any width, any colours since the check learned to
  measure seams and decide motion for you. The page now says what CONTEST.md
  says, and names the places that have no outside art yet: SAKURA, STORM,
  CIRCUIT, TRAIN and 90S.
- **TOUCH and FULL SCREEN have been on by default since 1.23.0**, and their
  pages still said "it ships OFF" and "it is off until you turn it on". They
  now say where to turn them off, by the one path that exists: START - MODS -
  GEN 3 BOX - OPTIONS. (The two pages had also given two different paths.)
- **Twenty-seven artists**, not twenty.

The rule for NEWS_VERSION's test changed with it. It checked that
NEWS_VERSION differs from the manifest version, as a proxy for "the two are
not wired together" -- which fails on exactly the release that bumps the
panel, this one. It now checks the real thing: NEWS_VERSION is a literal
written in `main.lua`, and never newer than the version that ships.

## 1.24.1 -- an egg is an egg (#8)

The box put the hatchling on screen. A Gold egg is a whole Pokemon with
`isEgg = true` on it -- species, level, moves and DVs are the hatchling's
from the moment the Day-Care hands it over (`src/core/gen2/Breeding.lua:180`)
-- and every question this screen asked of it went to the species: the
picture, the level, the cry, the colours. So the cell drew a Smoochum and the
footer read `EGG :L5`, where the game's own PC and party draw an egg.

The cart answers every one of those with the same `cp EGG` test, and the
port with `mon.isEgg`. This screen now asks it in the same places:

- **The picture** is EggPic, the one the engine's own box and summary draw
  (`menu_gfx.eggHatch.egg`, `src/ui/gen2/BoxMenu.lua:852-860`), with
  ICON_EGG's first frame for a cache extracted before the extractor learned
  EggPic. It is asked BEFORE the sprite seam: a pack keyed by species would
  answer with the hatchling, and so would Wilds of Kanto's overworld sprites,
  which an egg now skips. It wears Gold's own EGG palette row and never
  animates -- Crystal's frames on the species record are the hatchling's too.
- **The footer** says `EGG` and no level, PCMonInfo's `cp EGG / ret z`.
- **PLACE CRY** plays nothing for an egg.
- **FIND** by species no longer lands on an egg of that species -- which was
  the same spoiler asked as a question. Searching `EGG` finds them.
- **SORT** by dex, level or type sends eggs to the end instead of among
  their own species; by name they sort as `EGG`.
- **The nurse** skips eggs, as HealParty does: an egg has no HP to restore.

STATS on an egg already opened the engine's own egg page, so that is
unchanged. Eleven checks cover it, and eight of them fail on 1.24.0.

## 1.24.0 -- Crystal animates its own Pokemon, so the box does too

**ANIMATE, and a calmer rate.** Twenty Crystal animations on one screen is a
lot of motion to read a box through, so the option offers ALL, ONE -- only
the Pokemon the cursor is on, which is the one you are looking at -- and
OFF. Which one the cursor is on is decided by IDENTITY rather than by
coordinates: the grid is redrawn from the save's own tables, so the mon
under the cursor IS the table the draw is handed, and nothing has to be
threaded through four call sites.

The rate went from six ticks a frame to ten. Crystal's own PokeAnim carries
a duration per frame and this does not read them, so the rate here is a flat
one -- and at six it ran a ten-frame Pokemon through a whole cycle every
second, which is a fidget rather than a breath.

The sprites in here were still. I said that was because the ROM ships one
picture per species and there were no frames to find -- and that is true of
Gold and Silver, and wrong about Crystal, which is the Gen 2 game that
moves.

The engine has been extracting those frames all along. A species record
carries `anim` with a `sheet` and a `count`
(`src/import/RomExtractorGen2.lua:1631`), and the sheet is a COLUMN of whole
pictures: the still one on top, the animation frames below it. That is the
same shape as an overworld sprite sheet, so it is drawn the same way -- one
quad, walked down the strip on the tick that was already there. Nothing is
probed and nothing guessed; the frames were in the cartridge.

Two limits, both deliberate. **Unown resolves its animation from the
LETTER**, the way its picture does -- each letter carries its own `anim`,
and taking the species' would put letter A's movement on all twenty-six,
which is the bug 1.23.1 just closed. And it runs on GRID BIG and full screen
only: CLASSIC draws a battle pic halved, and twenty half-size animations is
motion nobody asked for.

This does not replace the sprite-pack path added in 1.22.0. A pack that
numbers its frames still animates; Crystal's own frames are simply there
without one.

## 1.23.1 -- the Unown fix had a hole in it, and the reporter's save found it

The save attached to #7 settles what was actually stored, and it is worth
writing down because it is not what either of us assumed. In the box caught
with perfect DVs, every Unown carries BOTH:

    unownLetter = 17 (Q)     -- the letter it was caught as, kept
    dvs 15/15/15/15          -- which letterFromDVs reads as 26 (Z)

So the caught letter is not lost. `Unown.monLetter` prefers the stored field
over the DVs, and a test built from that exact pair -- perfect DVs, a stored
letter -- shows this screen asking for the stored letter's picture. That part
was already right.

**What was not right was the fallback 1.22.0 introduced.** `formSprite` never
answers nil: on a species with no `letters` table it returns the species'
own picture, which IS letter A's (`src/core/gen2/Unown.lua:325`). Since
1.22.0 the form beats a sprite pack -- so on any boot whose data carries no
per-letter art, that fallback won and put ONE picture, the A, on all
twenty-six forms. The bug 1.22.0 was written to fix, wearing different
clothes.

The form is now preferred only when there is a form: the `letters` table is
asked directly. Comparing paths does not work and the suite says so -- the
species record IS letter A's picture, so a legitimate A compares equal to it
and would be thrown away with the fallbacks.

Two new checks: an Unown with perfect DVs and a stored letter asks for the
stored letter's picture, and a species with no `letters` table hands the
question back to the sprite pack instead of answering A for everything.

## 1.23.0 -- full screen and fingers, out of the box

**FULL SCREEN and TOUCH now ship ON.** The grid is what this mod is, and on a
phone the Game Boy letterbox spends most of the glass on nothing; a d-pad
drawn over that glass is not how anybody reaches for a box. Both go back to
where they were from `START - MODS - OPTIONS`, and turning TOUCH off restores
the buttons-only screen exactly, because the pointer hook returns before it
looks at anything.

Flipping a default is not free and it showed: ten checks failed at once,
every one of them written when the answer was "off" and quietly assuming a
160x144 surface with no widescreen and no fingers. The suite pins the old
values at the top so those blocks keep saying what they meant, and the
SHIPPED defaults are asserted separately against the options schema -- which
is the only version of them that reaches a player.

## 1.22.2 -- one plain box was greying out its neighbours

**The background went greyscale after a pinch.** The pinch was innocent: all
it did was move the cursor.

The base palette zone covers the WHOLE surface, and it was chosen by looking
only at the box the cursor happened to be on. With one box filling the glass
that is the same thing. In full screen it is not -- several boxes are on
screen at once, each wearing what its owner chose -- so a cursor sitting on a
box with no wallpaper fell through to the GRAYS zone, and a GRAYS zone
flattens everything under it. One plain box took every painted scene beside
it down to four greys.

The question is not "does the cursor's box have a scene" but "is there
painted art anywhere on this surface". If there is, the surface opts out of
the remap and every panel keeps its colours.

**The release notes now say the touch layer exists**, since 1.22.0 changed
what the screen does and this panel is meant to open exactly then. It ships
OFF, and the second page says where to turn it on.

**Thirteen checks were silently not running.** Three blocks guarded
themselves on `screen.layoutOf`, which this screen does not have -- it
exposes `screen.layout` -- so the guard was always false and every assertion
behind it was skipped, including the full-screen palette ones added earlier
today. The suite is 519 checks now, up from 498 with nothing removed.

## 1.22.1 -- the touch landed on the wrong cell

Two faults in the layer that shipped yesterday, both from the same root:
a coordinate is worth nothing until you know which space it is in.

**The point arrived in WINDOW units and was read as surface units.**
`ev.gameX/gameY` are LOVE window units -- the viewport only ever subtracts
an origin from them (`src/render/GameViewport.lua:127-133`, no scaling
anywhere) -- while the cells are laid out on this screen's own surface,
which something then scales into the window. Feeding one to the other asks
which cell sits at pixel 700 of a 296-wide screen, and the answer is
nonsense that happens to look plausible on a 1:1 boot.

There are two scalers, so there are two answers. On Gold this screen scales
itself in `drawWidescreen`, and it now records the numbers it used. On Gen 1
the renderer does it, and `Renderer:frameRects` hands back the UI surface's
origin and draw scale -- `uox/uoy` and `Ux/Uy` -- which is that transform
read forwards. Either way the finger is brought onto the surface first and
`hitAt` is asked a question in its own units.

**The pinch was writing into the void.** `mod.options` is read-only: it has
`define` and `get` and nothing else (`src/mods/Loader.lua:1493-1510`). The
two-finger gesture called `mod.options:set("grid", ...)` -- a function that
does not exist -- inside its own `pcall`, so it failed silently and the
gesture appeared to do nothing. The choice lives in the SAVE now and is read
back ahead of the option, so the size a pinch leaves you on survives leaving
the screen.

**A drag did nothing in full screen.** On the ordinary screen one box fills
the grid, so a drag means "the box before / the box after" and `changeBox`
is the right verb. In full screen several boxes are on the glass at once and
that verb only hops the cursor between panels already visible; what scrolls
is `pageBox`, and it moves by a ROW of panels. The drag also offered only
the horizontal axis, while on a phone the panels stack downwards -- so the
one gesture that could have worked was the one not being listened for. Both
axes are offered now and the screen decides which one means anything on the
layout it is wearing.

Five new checks, and they fail on the old code: a window point under a known
transform lands back on the cell it was drawn in, the raw unconverted point
does not, and a drag scrolls the page in full screen while the axis with no
panels on it is left alone.

## 1.22.0 -- fingers, and the Unown letters again (#7)

**A sprite pack was overruling the Unown form.** 1.21.3 resolved the letter
from the mon and then let a pack's answer win over it -- "a pack that
deliberately answered with its own art keeps it". That was the wrong call,
and it is why the letters were still all the same after that fix while the
game's own PC showed them correctly, which is exactly what the reporter
said and what made it findable.

The engine's Gold box never asks the sprite seam at all: it reads the
species record and puts the form over it
(`src/ui/gen2/BoxMenu.lua:668-676`), so a pack cannot reach an Unown there.
This screen does ask -- that is how a Crystal pack's art gets on screen at
all -- and a pack answers the ONE Unown picture it has, because
`pokemon.sprite` is keyed by SPECIES and knows nothing about letters. One
picture went onto all twenty-six forms.

For Unown the form wins now, full stop, as it does on every engine screen.
A pack that really wants to draw the forms still can: the place the engine
reads them from is the species' own `letters` table, one entry per letter,
and that is where `formSprite` looks. What a pack may no longer do is
replace twenty-six pictures with one through a seam that only knows
species. The Pokedex mod had the same ordering and the same fix.

Four new checks: with a pack installed that offers a single Unown picture,
three different Unown must still ask for three different files.

**TOUCH, off by default.** While it is off this screen is exactly the screen
it was: the pointer hook returns before it looks at anything, so the grid
keeps whatever shape GRID was set to and no finger can move it. That is the
whole of "touch disabled means standard" -- there is no special case for it
because there is nothing to special-case.

**A tap moves the cursor; a second tap on the same cell is A.** On a phone a
cell is a few millimetres across, and acting on the first touch means acting
on whatever you happened to land on. The second tap does not reimplement
anything either: it queues a real button press through `mod.input:tap`, so
it goes down whichever of the four branches A already means here -- grab,
put down, tick, or open the marking window. A fifth answer written for touch
would have drifted out of step with the other four.

**A drag walks the boxes**, through `changeBox` itself rather than a second
idea of what "next box" means -- the wrap, the panel bookkeeping and the
party guard all live in there already. Travel is clamped: a pointer that
teleports arrives as ONE enormous delta and would otherwise fling you
through every box at once.

**Two fingers drive GRID.** Not a zoom of its own -- this grid has exactly
two cell sizes and already has a setting that picks between them, so
spreading asks for the bigger cell and pinching for the smaller. Because it
is that same setting, the change survives leaving the screen, and there is
no second hidden zoom to reconcile with the first.

The on-screen pad keeps first refusal by contract rather than by arithmetic
here: a pointer that begins on a virtual control belongs to the pad for its
whole life and never reaches the hook. And a finger that lands while a menu
is open does nothing, because the state on top of the stack owns the screen
and this grid is not it.

Fourteen new checks: a finger lands back on the cell it was drawn in, the
first tap only moves, a drag changes box and comes back, and a point outside
the grid is nobody's cell.

## 1.21.4 -- the marking window works, and the notes stop interrupting

**The notes popup opened when it had nothing to say.** The gate was
`newsSeen() ~= NEWS_VERSION` -- DIFFERENT-FROM, where it should have been
OLDER-THAN. Different is true in both directions, so a save carrying a
*newer* stamp than the build it is running -- anybody who tried a prerelease
and went back to stable, or installed an older build on purpose -- reopened
the panel and was told about features that build does not have. It is
`olderThan` now (`main.lua:4678-4711`), which is false going backwards.

The rule this panel follows is written down where it can be read before the
next bump: **it opens on a first install, and on an update that actually
carries the thing it describes.** `NEWS_VERSION` is not the manifest's
version and must never be wired to it -- it is the version that last changed
what the mod DOES. 1.21.1, 1.21.2, 1.21.3 and this release all sit behind
`NEWS_VERSION 1.21.0`, so none of them interrupts anybody: fixing a bug is
not news.

A test pins all of it, including the case this release exists to fix (`a
newer stamp does NOT reopen the panel`) and the rule itself -- the suite
fails if `NEWS_VERSION` is ever set equal to the shipped version.

**The suite carried the same trap and it went off.** Both test files copied
the mod's `NEWS_VERSION` into a literal of their own. The dex's copy parted
from the mod the moment its constant moved, the popup opened in every screen
the file builds, and seven checks failed in places that have nothing to do
with release notes. Both files now stamp a far-future version instead, which
survives any bump precisely because the check is older-than.

**On Gold every Pokemon was grey, caught ones included -- and the real
reason was that this mod asked the wrong table.** `PaletteFX.monPal` reads
the GEN 1 pack (`data.palettes`, `src/render/PaletteFX.lua:435-444`) and
answers nil on a Gold boot: nil colours, no shader, four DMG greys. Gold
keeps its own table and its own reader, and its own screens use them --
`Palettes.monColors(data.gen2Palettes, species, shiny)`
(`src/ui/gen2/BoxMenu.lua:683-684`). Same answer shape, four colours
lightest first, so only the question changed. Shiny travels with the MON
rather than the species, so the picture's own Pokemon is passed along and
a shiny gets the pair Gold reserves for it.

Alongside that, `remapOff` also answered **false** on Gold, on the belief that Gold
colours its own pictures. It does not: Gold composes through `Game2`, which
never runs the palette pass at all -- it does not even ask a state for
`uiSize` -- so no zone is ever emitted and nothing else is coming. The
answer was `species = nil` into `paintPic` and four DMG greys on screen. It
answers true there now, and the tile-alignment tests below it are skipped on
that path because they are about addressing a zone and there are no zones.

**A wallpaper belongs to ONE box, and the surround is blank.** Full screen
painted the cursor box's scene across the whole surface first and laid the
panels on top, on the argument that a plain margin read as "bande bianche
antiestetiche". From outside the code that does not read as a choice, it
reads as a fault -- "LO SFONDO E' SOLO PER BOX. LO METTE ANCHE AL WRAPPER
DELLE BOXES" -- and it is one: box 2's sky ended up behind boxes 1, 3 and 4
as well, so a per-BOX setting quietly became a per-SCREEN one and the boxes
that had chosen their own scene looked like cut-outs pasted onto somebody
else's. The surround is white now and every scene stays inside the panel
that chose it.

Two faults in the same panel, reported together as "la MARK MODE non
funziona, nel menu non c'e' cursore". Both were real, and both were in the
window itself rather than in the mode that opens it.

**DOWN did nothing.** PLAN.md specified the marking window as a ROW of four
symbols and gave it LEFT and RIGHT (`marking window | LEFT / RIGHT, A, B`).
`drawMarkWindow` draws the four names STACKED, one per line, `rowY + 10` at a
time. The drawing moved to a column and the keys stayed on a row, so the
press anybody actually makes on a vertical list moved nothing at all -- and a
panel that ignores the obvious key reads as a dead panel, which is exactly
how it was reported. Both axes work now (`main.lua:3512-3518`). The vertical
pair is the honest one because the list is vertical; the horizontal pair is
kept because somebody learned it in 1.6.0.

**The selected row wore a rectangle, not the arrow.** The chosen line was
marked by ruling a thin black box around its text -- on a white panel, beside
black text, which is not a cursor but a border. Every other menu in this game
marks its row with `Theme.cursor` through `Font.drawCode`, ListMenu included
(`src/ui/ListMenu.lua:371`), and so does this window now, in the left margin
with the text moved one glyph in to make room (`main.lua:4869-4880`). The old
outline is kept for a boot where `src.ui.Theme` did not load, since a border
beats no mark at all.

Both are covered by tests that go red without the fix -- `DOWN moves to the
second symbol` and `exactly one arrow is drawn in the marking window`, the
latter failing `got 0, want 1` on the old code, which is the bug stated as a
number. The suite is 462 checks.

Nothing else changed: MARK MODE itself toggled correctly all along, the
footer said `MARK MODE B:DONE` all along, and A on a Pokemon opened the
window all along. What was broken was what happened next.

## 1.21.3 -- every Unown was an A (#7)

Reported with a video from the Ruins of Alph: a box of Unown, every one of
them drawn with the same shape, while the footer named the letter correctly
underneath. Nothing was written to the save -- the Pokemon are exactly as
they were caught -- but the grid showed one form for all of them.

An Unown's letter is a property of the MON: GetUnownLetter packs the middle
two bits of its four DVs. The species record's own `spriteFront` is letter
A's picture, so a screen that resolves art from the species draws a boxful of
identical As. Every engine screen that draws an Unown resolves the form first
-- BoxMenu, SummaryMenu, the #DEX -- and this one did not.

The form is resolved between the two candidates that were already there: a
sprite pack that deliberately answered with its own art keeps it, a
pass-through hook falls to the letter, and a mon with no DVs to read is left
to the species record rather than being coerced into an A.

Thanks to @deilwynna for the report and the video.

## 1.21.2 -- the art at the size it was drawn, and no sliced boxes at the sides

**A painted wallpaper is never magnified past twice life size.** The scale
was taken from the height being filled, which is fine until something asks
for a tall one: the Pokedex's full-screen canvas is 576, so a 144-tall strip
came out at four times and a 64-pixel tile at NINE -- four bricks filling a
phone. The scale is the smallest whole one that covers, capped at two, and
what the cap leaves over is REPEATED rather than magnified. These strips
loop; repeating is what they are for.

**No more sliced boxes at the sides in full screen.** Two versions of a side
strip were tried and both were reported the same way. The reason is that the
margin in that layout is forty pixels beside a panel of a hundred and fifty:
a column standing in it reads as a broken part of the box next to it rather
than as a neighbour. PEEK stays where it works -- the strip under the last
panel, and the sliced neighbours in the single-box layouts, where the grid
really is centred with a margin either side.

**The suite measures the art now.** It lends drawArt a 320x144 strip and a
64x64 tile, draws them into the five shapes this screen fills -- Game Boy,
BIG, a panel, the Pokedex's tall canvas -- and fails if anything is drawn
above twice life size or leaves the bottom of its rectangle bare. Putting
the old line back fails it with "x4" and "x9", which is what the photographs
showed.

## 1.21.1 -- the stray column in CLASSIC full screen

One panel across and four deep -- which is what a phone gives you in
CLASSIC -- left no room under the last box for the PEEK strip, so it fell to
the sideways branch and drew the next box's column at the TOP of the
surface, against box 1. A lone file of empty cells beside a full box reads
as a broken sixth column of it, not as the next box: "boxes con Classic ha
il layout rotto", and it was.

The sideways peek is drawn beside the LAST panel now, where the box after
the last one belongs, and it wants a whole cell of width rather than twenty
pixels -- a sliver of a slot is a smudge at the edge, not a box you can see.

**And the other margin carries the box BEFORE the first one**, sliced by the
left edge the same way. One panel across leaves a band of nothing at each
side; with a neighbour in both the layout reads as a shelf you are standing
in front of instead of a column that has drifted off-centre.

**The suite draws now.** Every WHAT'S NEW page, in CLASSIC, BIG and full
screen. The Pokedex mod shipped a popup that called a function that did not
exist and closed the application on its first frame, with a green suite
behind it, because nothing in either file had ever called draw().

## 1.21.0 -- a popup that says what changed, and where the thing is

"ho come la sensazione che nessuno vede le nuove feature". Three releases
added a wallpaper per box, a full-screen layout, the boxes either side and a
contest anybody can enter -- and every one of them lives behind a menu or an
option. A player who never opens OPTIONS never learns that FULL SCREEN
exists.

**WHAT'S NEW.** The first time the box opens after an update, or after you
install it, a popup says what changed and, more to the point, WHERE the
thing is: which menu, which option row, which keys. Six pages, ordered by
how hard the feature is to reach -- what you can see straight away first,
what needs two menus last, because that is the order in which somebody stops
reading. The accent colour marks the line that names the thing, and the
contest. `A` turns the page, `B` closes, and it does not come back until the
next version.

It is written in Game Boy pixels and drawn at whole scale, so BIG and full
screen get the same page twice the size rather than the same page in a
corner in tiny text. The panel is drawn in real colours and reported as
trueColor, or the frame's shade remap would flatten the accent into one of
four greys. The suite measures every line against the panel it is drawn in.

`BOX MENU -> WHAT'S NEW` reopens it whenever you like.

## 1.20.0 -- the scene under the Pokemon, and GRID means something again

Three faults, all reported from photographs of a phone.

**The wallpaper filled 144 rows of a 244-row panel.** A painted scene is a
strip 144 tall, and the code scaled it by `floor(height / 144)` -- right when
the target is a whole number of strips tall, and wrong for a FULL SCREEN
panel, which is not. So every box wearing an artist's wallpaper drew its
picture across the top of its panel and left a hundred rows of white under
it. It scales to COVER now, and the crop is taken from the middle of the
picture rather than from the top.

The margins that the panels never quite tile now wear the cursor box's own
scene instead of white, which is the same complaint -- white bands -- moved
from the header to the border.

**GRID went back to meaning something in full screen.** It used to be
overridden outright, on the reasoning that a surface chosen from the window
is neither of the two fixed layouts. True, and beside the point: GRID picks
the SIZE OF A CELL, and that question has two answers on any surface.
CLASSIC now gives 28-pixel cells and panels to match -- four boxes at once
on a phone instead of two -- and BIG keeps the 56-pixel cells where a
battle picture is drawn whole.

**A Pokemon in a box no longer repaints the wallpaper behind it.** The
per-species palette zone is a RECTANGLE and the shade remap inside it reads
the red channel: a pale sky is shade 0, and shade 0 in a species palette is
white. So an occupied cell had its scene repainted -- white where the
picture was light, the species' colours where it was dark -- while the empty
cell beside it kept the scene. Over a wallpaper those zones are gone and the
species' colours are sent to the PICTURE instead, which is a shape rather
than a rectangle. The Pokedex mod shipped the same mistake and it was
reported there first, as a white card under every caught Pokemon.

Also: the full-screen party pane wears its scene in colour rather than
flattened onto four greys, and wallpaper surfaces are cached per size
instead of one at a time, which stopped a full-screen frame from building
and throwing away three canvases every frame.

**`tools/render_screen.lua`** draws the whole screen -- panels, scenes,
cells and clipping -- to a file without a ROM or a window. Every fault above
was invisible to the wallpaper renderer, which draws one scene at one size,
and obvious in the first screen it rendered.

## 1.19.0 — the boxes either side, and moving a handful at once

Two things Pokemon Box on the GameCube does that this screen did not.

**PEEK NEXT BOX.** The neighbours show through at the edges, sliced by the
screen: a strip of each one's own wallpaper with a column of its slots over
it. It is what makes storage read as a shelf you are standing in front of
rather than a page you are turning -- you can see that there IS a box that
way, and roughly how full it is, before you walk into it. In full screen it
goes where that layout leaves the room: under the last panel in the hand,
beside it turned sideways. On by default, and a switch for anyone who
wants the plain grid back.

**MOVE MANY.** In the BOX MENU: A ticks and unticks, START moves everything
ticked into the box you are looking at. A storage screen that moves them one
at a time is one you use twice and then avoid.

It refuses rather than half-moves. A destination without room for all of
them leaves both boxes exactly as they were, because a partial move of a
selection you cannot see the end of is worse than no move at all. The ticks
belong to the box they were made in, too: ticking in one box and walking to
another would otherwise build a selection whose slot numbers mean different
things in different places.

**And a bug from a photograph:** full screen drew an empty outlined box in
the top-left corner -- the MENU affordance of the single-box layout, on a
screen that has no header row because every panel carries its own name.

## 1.18.0 — FULL SCREEN, finished, and the Pokemon drawn whole

**The cell in full screen is 56, not 28.** 56 is the size a battle picture
actually is: at 28 it is drawn halved, and a halved Pokemon is the thing to
fix rather than the thing to fit more of. The room full screen buys goes on
the Pokemon being whole and sitting comfortably first, and on showing more
than one box second -- two boxes on a phone, four turned sideways, rather
than eight cramped ones.

That needs a canvas at least one panel wide: a surface shaped exactly like a
narrow phone is 256 across and a 5x56 box is 288, so full screen widens past
the window's shape by that much. It costs a thin band at the sides and buys
a Pokemon you can see.

The WIP also comes off. Three things earned it and all three are done:

**The BOX MENU opens from every panel.** Each panel is a box with its own
name, UP from its top row lands on that name, and A there opens the menu for
*that* box. The cursor mark sits on the name it is on, so on a screen with
eight boxes there is no question which one you are about to act on.

**FIND and JUMP TO BOX bring their box to you.** They set the current box,
and with one box on screen that was the whole job -- in full screen the box
might not be on the page at all, so the cursor stayed where it was, pointing
at a different box. One function now knows how to make a box visible, and
both callers go through it: the page moves, the panel follows, the cursor
lands in it.

**The party pane belongs to this surface.** It is centred on the screen with
the box's own scene behind it, rather than six cells on a white field
left of middle -- crossing over with SELECT should not look like leaving
the mod. It was mis-centred too: the arithmetic centred a six-column block,
and the party grid is three across.

Twelve new checks hold the invariant that matters: whatever moves the
cursor, the panel under it is the box being acted on.

## 1.17.0 — FULL SCREEN (work in progress), and the wallpapers it already had

**`FULL SCREEN (WIP)`** is a new option, off by default, and the label says
WIP because it is: the panels draw, each box wears its own wallpaper and the
cursor walks the whole screen, but this shape has not been lived in long
enough to call finished. **Everything else in this release is the stable
mod, unchanged.**

What it does: takes the shape of the device instead of a Game Boy screen and
spends the room on **more boxes at once** — as many 5x4 panels as fit,
across first and then down. In the hand that is four boxes stacked; turned
sideways it is eight, four across and two down.

**Every panel is a box with its own name, and the name is its way in.** UP
from a panel's top row lands on that panel's title; A there opens the BOX
MENU *for that box*. There is no single header row any more, because a
header row on a screen showing eight boxes would be the header of one of
them and not of the other seven. UP again continues to the panel above,
onto its bottom row: the cursor walks the screen without dead ends.

**The canvas takes the screen's proportions and fills it.** Two earlier
attempts chased whole-number scales for the sake of square pixels, and both
left black bands over a third of a phone's height. `wantsFillScale` — which
`Game:draw` reads off any state in the stack — asks the renderer to blit at
a fractional scale instead, so the surface is the window's own shape,
clamped to the 640x576 the engine will accept.

Three faults from photographs, all fixed here: full screen chose the
smallest canvas it could rather than the largest (the scale search never
tried 1 or 2, and `getDimensions` reports logical units, so a 1080-wide
phone reports about 405); UP from the top row reached a header that had
nothing under it and scrolled the page for no reason; and the cursor had no
mark on a panel name, so on eight boxes there was no telling where it was.

## 1.16.1 — full screen was picking the smallest canvas it could

Reported with a photograph: FULL SCREEN on, and the screen looked zoomed in
rather than opened up.

The scale search ran from eight down to three and **never tried one or
two** — the only scales a phone wants. `love.graphics.getDimensions` reports
LOGICAL units, so a 1080-wide screen reports about 405, and dividing that by
three gives a 160-wide canvas: five columns, one box, exactly the Game Boy
screen made larger. Which is the opposite of the option.

It tries every whole scale from one now and keeps whichever fits the most,
preferring the larger scale on a tie. At a reported 405x900 that is a
400x576 surface: **eight boxes** in the box screen and thirteen columns by
eighteen rows in the Pokedex.

Worth knowing: the engine will not take a surface past **640x576**, so on a
very tall phone full screen cannot both fill the height and show many boxes.
This picks many boxes, and the letterbox that remains is still far smaller
than the one a 160x144 Game Boy screen leaves.

## 1.16.0 — FULL SCREEN: more boxes, not bigger ones

A new option takes the whole device instead of a Game Boy screen, and
spends the room on **more boxes at once**: as many 5x4 panels as fit,
across first and then down, each with its own name and **its own
wallpaper**. On a phone that is eight boxes on one screen.

**The scale is chosen by counting panels, not by making pixels large.** The
first pass took the biggest whole scale that fits — which is what the
renderer letterboxes at — and that gave ONE box on a very large screen,
the opposite of the point. It now tries each scale from eight down to
three and keeps the one that fits the most panels, preferring the larger
when two tie. Three is the floor: below it a 28-pixel cell is smaller than
a fingertip.

Whole-number scales only, and the surface is rounded to whole tiles.
Neither is tidiness: a stretched surface would give pixels three rows tall
in some places and four in others, and a palette zone that starts mid-tile
lands four pixels off its sprite.

**The cursor walks between panels.** Off the right edge of one panel it
steps into the next; off the last panel in a row the page of boxes scrolls
by one and the cursor keeps going the way it was pushed.
`game.save.currentBox` follows the panel, so everything already written —
pick up, put down, SORT, WALLPAPER, BOX HEALS — works on "the box the
cursor is in" without knowing panels exist.

**Coloured cells have a ceiling of forty.** Every species palette is a blit
of the whole canvas, scissored; twenty-one is what BIG has always paid, and
eight panels would have asked for a hundred and sixty. Past forty the cells
stay in the base tones, which is what CLASSIC looks like anyway. That is a
frame-rate decision, not a palette one.

**On Gold too.** `Game2` never asks a state how big it would like to be, so
`uiSize()` is dead there — but it does have `drawsWidescreen` /
`drawWidescreen`, which gen3_dex has used since its BIG landed. Same twelve
lines here: fit the surface at a whole scale, centre it, and let `self:draw`
draw exactly what it draws anywhere else.

## 1.15.0 — the painter moves out, so other screens can use it

The wallpaper painter lived inside this screen's constructor, which was fine
while this screen was the only thing that wanted a scene behind it. It is at
mod scope now and **exported**: `mod.exports.paintWallpaper(paper, w, h,
style, tick)` draws any of the ninety-one at any size, and
`mod.exports.reshadeWallpaper` resolves a style's own palette.

gen1recomp-gen3-dex 0.8.0 draws through it, so a player with both gets the
same scenes in both screens and **the art ships once**, in the mod that owns
it. The seam is `mod.find`, never a manifest dependency: no dex, old dex, or
a dex that raises changes nothing here.

Nothing about this screen changed. The suite still drives `drawWallpaper`
and `drawArt` off the screen, the offline renderer still renders all
ninety-one, and taking the tick as an argument rather than reading it off a
screen was the only change the move required.

## 1.14.2 — the grid stops being a sheet of milk

`SLOTS` defaults to **15%**, down from 40 and then 25, and the ladder gains
10% and 15% steps. Twenty cells of white over a painting is a wash the grid
wins: what says "slot" is the cell OUTLINE, and the wash only has to lift a
Pokemon off a busy patch. Anyone who liked it heavier has every old setting
still there.

`CONTEST.md` also says how the contest actually works, which it never did:
entries are taken as they arrive rather than in rounds, the check measures
and cannot merge, the repository owner merges, and the two things that get an
entry turned down are a licence that is not CC0/CC BY and art that swallows
the grid. Voting is what happens if more entries arrive for one scene than
the shelf holds -- thumbs on the contest issue, scene alone and scene with
the Pokemon over it -- and until then the bar is "clean licence, and it looks
good with twenty sprites on top".

## 1.14.1 — four things a player saw that the harness could not

**AURORA ran like a screensaver.** Its curtains crossed the frame in a few
seconds. The real thing is something you notice has changed rather than
something you watch move, so it runs at a quarter of that now, twinkle
included.

**TRAIN's poles were a picket fence.** At 46 pixels apart there were four in
frame at once, which reads as a fence rather than as a line being travelled
along. They are 96 apart now — one, sometimes two.

**And what TRAIN frames is mountains.** Rolling green humps read as a park;
what a train window shows is distance. Three ranks of peaks with snow on the
far one, and the profile is built from TRIANGLE waves rather than sines,
because a sine gives a rounded hump and a range of humps is not a mountain.

**`SKY < FUPI >` and `FOREST < MARCAVIS >` are gone.** Both were broken and
both had shipped: Fupi's was a fragment of rock in a category called SKY,
and Marcavis's was a row of enlarged grass blades that read as a barcode.
The automatic cut got them past a check that measures loops and heights but
cannot see a picture. Ninety-one wallpapers now, and every place still has
at least five.

## 1.14.0 — five ways into every place

**Ninety-four wallpapers, and no scene with fewer than five.** Sixteen
places, five to seven entries each, and every one of them is a different
picture rather than a setting: SAKURA at night is not SAKURA with a toggle
on, it is a night hanami, and the menu lists it as its own hand because
that is what it is to whoever is scrolling.

The unlock was allowing more than one drawn entry per place. A style may now
carry its own four colours, and optionally another scene's pattern: CIRCUIT
comes in amber, blue, red and mono; 90S in mint, sunset, grape and mono;
STORM at night, at dusk, in sea green and in grey. They are named GEN3 so
nobody reads them as somebody else's work -- they are drawn here, in this
file, like the first one.

**AURORA moved into SKY.** A sky with the lights in it is still a sky, and
one hand on a category is not a category.

**Captions: black, or white over a dark scene. Nothing else.** This is the
third answer to the same question and the first plain one. A white plate
read as a sticker; letters in two tones of the scene's palette came out fat
and doubled over a pale sky. Type over a picture wants the simplest thing
that stays legible.

**STORM runs at a quarter speed.** Rain crossing a 160-pixel screen at a
plausible rate is not rain, it is static -- the drops are gone before the
eye resolves them. Slowed down you watch individual drops fall, which is
what weather looks like through a window.

**SLOTS defaults to 25% instead of 40%.** Ninety-four wallpapers is a lot of
work to hide behind a wash.

One bug worth naming: STORM's timebase was declared halfway down its own
branch, after the clouds that used it, so every STORM entry raised on the
first frame. The suite was green throughout -- it draws SEA -- and the
offline renderer is what caught it, because it draws all ninety-four.

## 1.13.0 — sixteen more hands

Forty-eight entries across seventeen places now, by twenty-nine different
hands. What went in this release, all CC0 and all credited in the menu:

| Scene | Added |
| --- | --- |
| SEA | Reactorcore |
| FOREST | marcavis |
| CAVE | PWL, JonathanPalmerGD |
| CITY | ansimuz (Warped City, Warped City 2) |
| SNOW | Tio Aimar, rubberduck |
| NIGHT | fridaruiz, tigitalart |
| DESERT | Cethiel, bevouliin.com |
| SPACE | Rawdanitsu, Bonsaiheldin, Screaming Brain Studios |
| CASTLE | rubberduck, ansimuz |

SKY, SNOW, NIGHT and SPACE have five or more hands on them.

**What the hunt actually costs, and where it stops.** Finding the pack is
the easy half; cutting it is the hard one. A pack's own background is often
mostly sky, so "the busiest 144 rows" lands on a bank of cloud and returns a
picture of nothing -- the band is now weighted towards the bottom of the
frame for landscapes, because that is where a scene keeps its subject. Six
candidates were built, looked at and thrown away for every four that stayed:
a cover image with the word ENVIRONMENT printed across it, a sheet of
character sprites, a flat brown texture, a fish.

SAKURA, AURORA, STORM, CIRCUIT and TRAIN still have one hand each. CC0
parallax art for a cherry tree, an aurora, a circuit board or a train window
is not a thing that exists in quantity, and the honest options were to ship
bad crops of the wrong picture or to say so. Those five are the most open
doors in the mod, and CONTEST.md is how they get opened.

## 1.12.0 — five places that were only ever a list

**SAKURA, AURORA, STORM, CIRCUIT and TRAIN.** These were proposed once and
then left in a message, which is the worst place for an idea to sit. A
cherry tree seen from underneath with the branch across the top and the
water doubling it; curtains of light over a snow field, drifting at three
speeds; rain at three depths with a flash you catch out of the corner of
your eye; a board with traces that turn at right angles and a charge running
ALONG one rather than a glow sitting on it; and the view out of a train
window, where the motion is the subject -- poles snapping past, hills
turning slowly, wires dipping between.

Seventeen places now, PLAIN and FAVOURITE aside.

**FAVOURITE is last, and stays last.** Up and down walk the list of places,
and a category that is a pointer to another one has no business sitting in
the middle of the real ones, where it reads as a scene that failed to draw.
However many places get added in front of it, it is the end of the walk.

**Captions are written in the scene's own two ends.** Below `SOLID` bands
each caption used to sit on an opaque plate, which worked and looked like a
sticker. The letters are drawn in one end of the scene's palette now with a
one-pixel edge in the other -- light letters with a dark edge over a
volcano, dark letters with a light edge over a desert -- so the contrast is
between two colours that came out of the same four the picture was painted
with. It is not sampling the pixels underneath: reading a canvas back every
frame would cost a GPU round trip for a decision that changes only when the
wallpaper does, and the palette already says what is down there.

## 1.11.0 — four more places, seven more hands

**DESERT, VOLCANO, SPACE and CASTLE.** Four scenes the box did not have,
drawn here in code the way the other eight are: dunes under a low sun with
the air moving over them, a lava floor with the crust drifting on it and
embers going up, three depths of star with a ringed planet low on one side,
and a castle wall with weather in the window and two torches out of phase.
VOLCANO and SPACE run their ramp backwards the way NIGHT does, because a
volcano and deep space are dark rooms and a palette that starts light would
have made them grey ones.

**Seven new artists**, all CC0, all credited in the menu and in
`THIRD_PARTY_NOTICES.md`: Emcee Flesher (DESERT and SNOW), Tio Aimar
(VOLCANO), TheClicketyBoom (SPACE), Jetrel (CASTLE and SNOW), GrumpyDiamond
and Fupi (SKY), LLGD (NIGHT). SKY now has five hands on it, SNOW four.

**How the strip is cut matters more than the scale.** A pack drawn at 1280
on a side does not keep its scene at the bottom: it has sky above, ground
below and the picture in between, and taking the bottom 144 rows returns
flat colour. The 144 rows kept are chosen by measurement now -- the busiest
band for a landscape, the brightest for a nebula -- and a layer shorter than
the strip is settled onto its floor rather than left floating. A nebula is
composited over the black it was drawn against first, because thresholding a
glow's alpha erases it, and it is not quantised at all: on a nebula the most
frequent colours are all nearly black, so reducing the palette paints the
light black too.

**Horizons are drawn as a profile, not as triangles.** The first pass at the
dunes and at the volcano's ridges came out as a zigzag fence. Two sines of
different periods with a hashed wobble give a ridge that repeats without
reading as a pattern.

## 1.10.2 — GRID BIG gets its wallpapers back

Three separate faults, all of them on BIG, all of them photographed by a
player rather than caught here:

**The scene was grey while the Pokemon were in colour.** Every wallpaper is
painted in its own RGB -- `shade()` reads the scene's palette directly, and
an artist's strip arrives already coloured -- and BIG then ran the finished
picture through the shade-remap a second time, flattening it onto four tones
of the palette it was already using. The surface under a wallpaper now opts
out of that remap and shows what was drawn. The per-species cells are drawn
over it afterwards exactly as before, so the Pokemon keep their own colours;
PLAIN and the party pane still take plain greys.

**The drawn scenes sat in one corner.** Ten roofs eighteen pixels apart is a
street across a 160x144 screen and nothing wider. Handed BIG's 320x288
canvas, the scenes painted that same street in the bottom-left and left the
rest white. BIG is the Game Boy screen at twice the density -- a 56-pixel
cell is a 28-pixel cell doubled -- so the scene is drawn at scale two now
rather than taught a second geometry: same composition, square pixels.

**Half of every painted picture was off-screen.** A strip is two screens
wide, which is what keeps a moving layer's seam out of sight; a STILL layer
then showed its left half for ever, so each artist's composition was cropped
down the middle. A painted layer now pans slowly across the width it has
spare and turns back before the join could show -- so the whole picture comes
round in time, the scene is never dead, and the seam is still never on
screen. With ANIMATE off it holds at the centre of the painting.

**On Gold the scene landed outside the screen.** Every pattern draws
deliberately past its own edges -- waves start at -8, the 90s shapes at -30 --
and on a Gen 1 boot that costs nothing, because `Game:draw` asks the top
state for a `uiSize` and gives the UI a canvas of exactly that size, which
clips. Gold has no such hook: `Game2` composes states straight into a
window-sized canvas, so pink and cyan shapes were scattered over the white
border AROUND the Game Boy screen.

Two attempts at fixing that with a scissor were wrong, the second one badly:
on Gold every wallpaper disappeared. A scissor is a rectangle in a different
space from the one being drawn in, and working out WHICH space -- through a
transform, a canvas and a device pixel ratio -- is a guess. So it stopped
guessing: the scene is painted onto a surface exactly the size of the screen
and posed at the origin. A canvas has no coordinates outside itself, so what
falls off the edge is gone by construction, on any boot, under any transform.
Without a canvas it paints straight to the screen as before -- spilling over
the border is a blemish, and a blemish beats a blank box.

**The white slab over GRID BIG.** The title's band was drawn as tall as the
margin above the grid. In CLASSIC that is the same 14 pixels as the caption
and always was; in BIG the margin is 32, so the title sat on a white slab
with twenty-two empty pixels under it -- a white border across the top of the
scene. Both bands are the height of their caption now, on either grid.

**The bands are not white.** White is a sticker laid on a picture. Every
scene carries four tones and the lightest of them is a near-white of the
scene's own hue -- pale blue under SEA, cream under CAVE -- so the band is
painted in that and reads as part of the painting while still holding black
text. NIGHT is why the lightest tone is looked for rather than the first: its
ramp runs backwards and its first colour is nearly black.

**`GRID` is not shown on Gold.** It could never do anything there -- layout
reads CLASSIC whatever the option says, because `Game2:draw` has no `uiSize`
seam for BIG to ask through -- and it used to be listed anyway with
"(GEN 1 ONLY)" bolted onto the label, which is a menu row that exists to
explain why it does nothing. The options are published twice now: once at
load from the ROM version, and again on `game.ready` with a game in hand.

**BANDS, a new option.** The title row and the footer are painted back to
white because they are black text, and Gen 3 keeps its header on a solid band
for the same reason -- but the scene running under them is what people
actually want, so now it can: `SOLID` (the default, unchanged), `60%`, `30%`
or `15%`, where the wallpaper takes the whole screen edge to edge.

Below `SOLID` each caption sits on a plate exactly its own size. The first
attempt gave the letters a one-pixel halo instead and it was not enough -- a
photograph of BOX 1 3/20 over a pink sunset settled it: black letters on
cloud, outlined or not, are letters nobody reads. Type needs a surface, not
an edge. The row still shows the wallpaper either side of the words, which is
the whole point of turning the band down, and Gen 3 does the same thing with
the box name it lays over a wallpaper.

Three entries were also rebuilt, because looking at them offline is a thing
this repository can do now and nobody had:

- `FOREST < MATIASVME >` was a bare trunk and a green triangle on two flat
  rectangles. The pack is drawn at 1280x360 and the build had cut a 144-row
  window out of it, which is not a smaller picture but a fragment of a big
  one. Reduced by two and a half instead: sky, sun, three ranks of mountain,
  rocks and a moving tree line.
- `SKY < DUSTDFG >` had a slab of flat grey across its bottom half -- 64
  rows of nothing under art drawn at 160x80. It ships at its own scale now,
  160x144, so a CLASSIC screen holds the whole valley.
- `SEA < SCRIBE >` was an empty blue field. The seabed was in the source
  file all along, below the crop.

`tools/check_wallpaper.py` reads indexed and greyscale PNGs now, because an
artist exports what their editor exports, and a check that refuses to look at
half the pixel art on the internet is a check nobody runs. It also has a
`--raw` mode that feeds the offline renderer, which is what made all of the
above visible.

**And the tool the changelog promised.** 1.10.0 credited a renderer for
finally making these scenes possible to look at, then did not ship it: the
file had been written in a scratch directory and deleted before packaging, so
the changelog was describing something nobody could run. It is
`tools/render_wallpapers.lua` in the repository now. It stubs `love.graphics`
with a small rasteriser, asks the screen for its real `drawWallpaper` and
writes frames as raw RGB -- no ROM, no window, nothing reimplemented -- and
it renders at either grid size, which is how the corner bug above was caught
and confirmed fixed.

## 1.10.1 — the check caught what 1.10.0 shipped

`tools/check_wallpaper.py` exists because CONTEST.md promises entrants a
measurement rather than a review: it reports every layer's size, colours and
SEAM -- the mean difference between its first and last columns -- and says
whether that layer may scroll.

Run over the art 1.10.0 had already published, it failed six files. The fault
was mine and it was upstream of the art: the build forced every strip to 320
pixels wide by repeating a narrower source, which cuts the last copy in half
and destroys exactly the edge-to-edge continuity that makes scrolling
possible. Those layers were being slid anyway, dragging a visible join across
the box every few seconds.

They are named for what they are now -- `_still` rather than `_far`/`_near` --
and they hold still. Nothing was repainted; six wallpapers simply stopped
moving in a way they were never able to move properly.

Also here: the README's wallpaper section, which still described STRIPES,
CHECKS, DOTS and WAVES -- options that have not existed for two releases --
and now documents the chooser, the keys, the favourites and every artist by
name. Plus the pull request template for wallpaper entries.

## 1.10.0 — a wallpaper is a place and a hand

The seven scenes were drawn here, badly, and nobody had ever looked at them.
This release does two things about that: it makes them possible to look at,
and it stops them being the only choice.

**A renderer that did not exist.** A pattern that lives only as code cannot
be judged by reading it, and these never had been — the forest was a field of
green dots, the snow was invisible, the cave was a beige wall with teeth at
the edges. `tools/render_wallpapers.lua` stubs `love.graphics`, calls the real drawing
code and writes the frames out, so every scene in this release was looked at
before it shipped. It found a bug on its first run: NIGHT was passing a
NEGATIVE alpha to `setColor`, which LOVE tolerates in silence.

**All seven redrawn**, as tile motifs rather than vector shapes: trees with
trunks, waves with crests, a town under snowfall, a cave with pillars and
crystals, a crescent moon over the city, a sun over blocky clouds, stars that
are actually scattered rather than marching in diagonal columns. And **90S**,
which is not a place: two layers of shapes crossing in opposite directions,
the pattern that was on every folder in 1994.

**Other people's art, chosen by hand.** Nine wallpapers by seven pixel
artists ship alongside — ansimuz, MatiasVME, DustDFG, FabinhoSC, Admurin,
Scribe and leyren — under CC0 or CC BY, credited in `THIRD_PARTY_NOTICES.md`
and, more usefully, in the menu itself. The art ships **as the artist made
it**: CLASSIC shows it whole, and GRID BIG flattens it through the engine's
own palette pass, so one file serves both.

**The chooser is a place and a hand.** WALLPAPER no longer opens a list over
the box; it borrows the footer and lets the box itself be the preview:

    FOREST                     < ADMURIN > FAV

Up and down change the scene, left and right change the artist, and the
wallpaper behind is exactly what you will get. Every box keeps its own pair,
so two boxes can both be FOREST in two different hands. SELECT adds what you
are looking at to your FAVOURITES — press it again to take it out — and the
FAVOURITE category wears one of them. START shuffles both at once. Until you
touch the D-pad the footer says which keys do what, then gets out of the way.

**Only what loops, moves.** Each style ships as a stack of layers, and
whether a layer scrolls is measured rather than guessed: the mean difference
between its first and last columns says whether it continues into itself.
Clouds, water, mist and stars loop, so they drift; buildings, mountains and
rock do not, so they hold still. An earlier build slid everything and dragged
a visible seam across the box every few seconds.

Saves written by 1.9.x still work: a bare wallpaper name means that scene,
drawn here.

## 1.9.3 — a way out, the right colours, and the cell behind you

Three reports, three seams, none of them the same bug. 1.9.3-beta.1 went out
as a pre-release first, and two of the three reporters came back on it: the
soft lock and the follower's cell are confirmed fixed on a real screen, not
only in the code. The third (#4, Crystal sprites) is confirmed from the
engine's own trueColor contract and ships with them.



**START on a Pokemon soft-locked Gold (#5).** The two summary screens are
not closed the same way and this screen treated them as if they were. Gen 1's
pops itself — A or B off page two is `game.stack:pop()`
(`src/ui/SummaryMenu.lua:65`), so handing it the mon and walking away is the
whole call. Gold's does not: every exit path in `src/ui/gen2/SummaryMenu.lua`
ends at `self:close()`, and `close()` is `if self.onClose then self.onClose()
end` (`:664-666`). With no callback, B does nothing at all and the screen
stays on the stack forever. Gold's own PC passes one
(`src/ui/gen2/BoxMenu.lua:309-313`) and so does its party menu; this screen
was the only caller that did not. It passes one now, behind the same
`pcall(Screens.get, ...)` guard the vanilla PC uses, so an engine build
without the screen leaves STATS inert rather than throwing inside a menu.
Red, Blue and Yellow are untouched — that path was already right.

**Crystal sprites came out in somebody else's palette (#4).** Every cell
wears its species' four-colour SGB palette, and the renderer's shader reads
the pixels under that zone as four DMG greys and maps them onto those four
colours. That is right for a Gen 1 battle pic and wrong for art that is
already coloured: real RGB pixels pick their new colour by brightness, out of
a ramp that has nothing to do with them.

The engine has carried the answer all along, and this screen was throwing it
away. `Sprites.path` returns `path, trueColor` — the sprite mod's own word
for "this art is already coloured", set either on the species record or on
the ctx by its `pokemon.sprite` hook — and `picOf` captured only the path.
The flag now travels with the image to `drawPic`, which reports the rect the
coloured art covers through `PaletteFX.markTrueColor`. The renderer splices
those rects into the pass as `colors = false` zones and re-blits them
unshaded over the colourised frame, which is exactly what the engine's own
summary screen does with its pic (`src/ui/SummaryMenu.lua:118-124`). The cell
around the sprite keeps its species palette and the wallpaper keeps its own,
so nothing else on the screen moves. Wilds of Kanto's overworld sprites go
through the same path, read from that mod's own `trueColor` convention
(unset means full colour, `lib/sprite_providers.lua:119-125`). Vanilla art
never sets the flag: on a mod-free boot nothing is reported and the frame is
the one 1.9.2 drew.

**One test moved, for a reason worth writing down.** The engine now refuses a
mod any `src.*.gen2.*` module while the running game is Gen 1 — "the structs
it reads and writes are not this game's, so anything it stores lands on the
save in the wrong shape" (`src/mods/Loader.lua`, `crossGenerationDenial`).
The MAIL check here had been faking a Gen 2 save onto the Gen 1 harness, and
that is exactly the thing the rule exists to stop. Nothing in the screen
changed: on Gold the module resolves and the letters follow their Pokémon as
they always did. The test simply boots the generation it is testing now.

**The follower came back standing on you (#3).** 1.9.2 rebuilt the right
follower and put it in the wrong place, and the reporter said so. That is not
a choice this screen makes: `syncAll` always asks for `mapEnter = true`
(`lib/follower/control_engine.lua:4056-4060`), and a map entry with no walked
trail behind it parks the pack on the player's own cell so it walks out from
under him — the Red/Blue door-exit look (`:2418-2432`). Nobody walks anywhere
while the box is open, so that branch is the one that runs every time.

There is no mid-map mode on that export to ask for instead, so the cells are
remembered before the rebuild and given back after it, the way that mod's own
`placeTrailerAt` writes them (`:2199-2207`) and with the trail cell moved
along, since `pokepcTrailCells` is what the pack walks back down on the next
step. The restore is deliberately narrow: only a trailer that came back
standing exactly on the player is moved. A rebuild that changed the number of
followers goes down that mod's own grow/trim path with its positions already
intact, and this leaves it alone.

## 1.9.2 — the other follower, the one that was actually on screen

1.9.1 respawned the **engine's** follower when the party changed, and the
report stayed open. The reason is worth writing down: Wilds of Kanto does not
ride `PikachuFollower` at all. It keeps its own trailing entities and
designates the follower through save data (`pokepcLeader` /
`followerPartyIndex`) rather than party order — so 1.9.1 was rebuilding
something that was never the thing on screen.

That mod exports `syncAll(game, ow)`, and it does precisely what a map change
does, which is exactly what the reporter noticed fixes it: removes the
trailers, clears the player's cached control species, re-syncs the control
visual, and rebuilds the trailers with `mapEnter = true`. So the screen calls
it on the way out, next to the engine respawn, when the party changed.

Neither call is required for the other to work, and every path is guarded:

- **Wilds of Kanto absent** — `mod.find` answers nil, and only the engine
  follower is respawned.
- **Installed but switched off** — `mod.find` calls `isActive`
  (`src/mods/Loader.lua:1239`) and answers nil for a disabled or failed mod,
  so a player who turned it off does not have this screen reaching into it.
- **An older version without `syncAll`** — the export is type-checked and the
  screen degrades to the engine follower.
- **Gen 1 and Gold alike** — `src.world.PikachuFollower` is one of the fifteen
  names the Gen 2 adapter serves, and the live overworld is handed over under
  whichever name that game spells it (`game.overworld` or `game.world`).

The worst case anywhere is the behaviour before this release, never a throw
while the screen is closing.

## 1.9.1 — the follower is told when the party changes

Reported: deposit the shiny that is following you, withdraw an ordinary
Pokémon, close the screen — and the follower behind you is still the shiny
one, until you change maps or step into a Pokémon Centre.

Nothing here was wrong about the party: it really did change. What was missing
is that anything was **said** about it. This screen moves Pokémon with its own
table operations rather than through the vanilla PC's flow, and the follower
is spawned once and then left alone — it is rebuilt on
`PikachuFollower.onMapEntered`, which is exactly why walking through a door
fixes it. A follower mod reads the Pokémon at spawn time, so a stale entity
keeps the old species, the old palette and the old shininess.

So the screen now asks for that rebuild on the way out, and only when the
party it opened with is not the party it is closing with — identity, not
contents, so any swap, deposit or withdrawal counts and an untouched visit
does not twitch the thing behind you for no reason.

The respawn is `viaMapLoad = false`: the mid-map respawn the engine already
uses for a bike dismount or a revive, which puts the follower on the cell
behind the player rather than under him as a fresh map entry would.

One call covers both games. `src.world.PikachuFollower` is one of the fifteen
names the Gen 2 adapter serves, resolving to `src/world/gen2/Follower.lua` on
a Gold boot with the same signature; only the overworld is spelled
differently (`game.overworld` against `game.world`), and that is the one
branch.

## 1.9.0 — the box is somewhere, and a shiny is not its species

Two things: the wallpaper became a place, and issue #2 is fixed.

### The shiny fix (issue #2)

Two Pokémon of the same species — one shiny, one ordinary — drew the SAME
picture, whichever of the two was resolved first.

The screen was asking the wrong question: it read `spriteFront` off the
species record, and a species has one record and one path, so nothing in the
question could tell two Pokémon apart and a mod supplying shiny art was never
consulted at all. The picture now goes through `src/pokemon/Sprites.lua`,
which raises `pokemon.sprite` with the live mon in its ctx — the field the
engine itself calls "per-instance skins". The overworld-sprite cache was keyed
by species for the same reason and is keyed by the mon now, with weak keys.

Crucially, the per-instance answer is a **candidate, not a verdict**: a mod
that renders a Pokémon some other way (voxels, 3D) answers with something
`Assets.image` cannot load, and treating that as "no picture" drew an empty
grid. If it yields no image, the species record is used and the cell still
draws.

### The wallpaper

- **It covers the whole screen.** The scene runs edge to edge, margins and the
  gaps between slots included; only the title row and footer are painted back
  to white, because they are black text.

- **Scenes instead of shapes**, the way Gen 3 named its wallpapers after
  places: **SEA** (swell rolling opposite ways, bubbles rising), **FOREST** (a
  swaying canopy), **SKY** (two cloud layers at different speeds), **CAVE**
  (still rock, with a drip), **CITY** (a skyline whose windows light and go
  dark), **SNOW** (flakes drifting sideways as they fall) and **NIGHT** (stars
  twinkling out of phase, on the reversed ramp that makes it a real dark
  mode). PLAIN still draws nothing.

- **The grid's slots are laid over the scene**, and **`SLOTS`** chooses how
  opaque they are: CLEAR, 25%, 40% (the default), 60%, 80%. CLEAR is no slot
  at all — the scene straight through.

- **`ANIMATE`** (on by default) turns all motion off, and off is phase zero:
  pixel-for-pixel a still wallpaper, for anyone who finds movement
  distracting or cannot look at it.

Everything is drawn in code from colours authored in this repo. No art is
copied from anywhere and `modkit lint` reports no ROM-derived content.

The motion clock ticks once per **logic** step rather than per drawn frame, so
it runs at the same speed on any machine, and every scene's phase is taken
modulo its own period — a box left open for an hour draws what it drew in the
first minute.

## 1.8.0 — it runs on Gold

Same release as `1.8.0-beta.1`, shipped stable: Gold plays, so a Gen 2 player
should be updated into this rather than have to go looking for it.

Nothing about the Gen 1 screen changes. Every Gen 1 assertion in the suite is
the one it was, and the suite is green on both generations.

- **`"games": ["gen1", "gen2"]`** in the manifest. A mod is not loaded on a
  Gold boot unless it says it is for Gold; without the claim the manager lists
  it as `ENABLED (NOT THIS GAME)` and nothing else happens.

- **Fourteen boxes, not twelve.** Gold's storage is 14 boxes of 20, and this
  screen already read `Boxes.COUNT` and `Boxes.CAPACITY` rather than spelling
  either number, so the grid, JUMP TO BOX, FIND's wrap-around and the flat
  box-and-slot ring all widened on their own. On Gold those constants come off
  the engine's own adapter over `src/core/gen2/Boxes.lua`.

- **The summary screen is a different screen on Gold.** Gen 2's builtins carry
  a `Gen2` prefix and its summary takes an options table rather than the mon —
  `Screens.push(game, "Gen2SummaryMenu", { mon = mon })` against Gen 1's
  `Screens.push(game, "SummaryMenu", mon)`. START over a Pokémon opened nothing
  at all before this.

- **The stat block is Gen 2's.** `Stats.ensure` computes Gen 1's five stats,
  Special included, which is the wrong block for a Gen 2 mon: Gold splits it
  into `specialAttack` and `specialDefense`. A mon withdrawn on Gold now has a
  missing block filled by `src/battle/gen2/Mon.lua`'s own formula instead.

- **BOX HEALS works on Gold.** `Pokemon.heal` restores PP out of the Gen 1
  `Data` singleton and reads a stat block a box mon may not carry, so on Gold
  the guard around it made the whole feature a silent no-op. The Gen 2 path is
  `HealParty`'s own recipe read off `game.data.moves`.

- **MAIL is respected.** Gold keeps letters in `sPartyMail`, a sparse array
  keyed by *party slot*. This screen moves mons with its own table operations,
  so on a Gen 2 boot it now refuses to pick up or displace a party Pokémon
  holding mail — `Remove MAIL.`, the vanilla PC's own one-liner — and keeps
  every other letter aligned with its owner across the party changes it makes.

- **The BOXES row lands in the right PC.** On Gold the `ui.pc.items` hook fires
  at two menus: the storage system and the player's own ITEM PC. The row is
  added to the first and not the second, told apart by the `CHANGE BOX` row
  only the storage menu has.

- **`GRID BIG` is CLASSIC on Gold.** `BIG` is built on two Gen 1 seams Gold's
  boot does not have: `Game:draw` asking the top state for a `uiSize()` and
  then for its `sgbPalettes()` zones. `src/core/Game2.lua` does neither — it
  scales one Game Boy canvas — so a 320×288 layout would have been drawn into
  a 160×144 frame and fallen off the edge of it. On a Gold boot the option is
  read as `CLASSIC` whatever it is set to, and the OPTIONS row says so. Nothing
  changes for a Gen 1 save, including one whose option is set to `BIG`.

  The same seam is why a wallpaper's four colours do not reach the surround on
  Gold: the palette zones are a Super Game Boy trick, and Gold draws in colour
  of its own. The pattern is drawn as it always was.

## 1.7.0 — overworld sprites, when you have them

- **OW SPRITES** — when [Wilds of Kanto](https://github.com/YoDrehDenSwagAuf/overworld-spawn-mod)
  (`overworld_wild_spawns`) is installed and enabled, and `GRID` is `CLASSIC`,
  the box grid and the party pane draw that mod's own per-species overworld
  sprite in each occupied cell instead of the half-scale battle picture. It
  is a whole sprite rather than a halved one, at an integer scale, the same
  rule `picScale` already follows for a replaced battle pic.

  It is asked the way that mod is already proven to answer: through the
  follower sprite service behind the icons it draws in the vanilla party
  menu, which honours the **Sprite Style** chosen over there. Its general
  `spriteProviders` seam is tried second, so the feature survives if that
  party-menu path is ever retired.

  It does **nothing at all** unless that mod is installed: reached through
  the engine's own `mod.find`, not a manifest dependency, so this stays an
  optional enhancement rather than a requirement. `GRID BIG` is untouched --
  its cell is 56, a battle pic already draws there at scale 1, and a
  16-pixel overworld sprite would have to be blown up four times to fill it.

  Every call into the other mod's code is guarded: a missing handle, a
  black-fallback silhouette, or a resolver that throws all fall back
  silently to the battle picture that has always worked, rather than a
  half-drawn cell or a crashed frame. Nothing of that mod's art is copied
  into this repo -- this only ever asks it, at runtime, for a path.

  **On by default**, because with that mod absent the feature is one `nil`
  check and the picture this screen always drew.

## 1.6.1 — the menu you could not see

1.6.0 put six features behind the header row and told nobody it was there.
The footer hint that named it only ever drew on an **empty** cell, because an
occupied one shows the Pokémon's name instead — and the cell under the cursor
is occupied nearly all the time. So unless you happened to press UP on the top
row and notice something had changed, the entire release was invisible and the
screen looked exactly like 1.5.2.

Two fixes, both about being seen rather than about behaviour:

- **A MENU button is drawn on the title row**, right-aligned and outlined so
  it reads as pressable. It is the same menu the header's A always opened —
  no new binding, no new state, just the affordance the header needed from
  the start. The title gives way to it rather than running underneath: an
  eight-glyph box name plus ` 20/20` is wider than a CLASSIC screen has left
  once the button has its corner.
- **Opening the screen says `UP: BOX MENU` once**, through the ordinary notice
  channel, so it fades after a second and a half and the footer goes back to
  naming what the cursor is on. A hint that stayed would compete with the
  thing it was pointing at.

Nothing else changed. Every control, option and save field is exactly what
1.6.0 shipped.

## 1.6.0 — search, sort, marks, names, and a cry when it lands

- **FIND and FIND NEXT** — search every box by species, type, or mark. Open
  the BOX MENU and choose FIND, then pick a search kind: type a species name
  or nickname substring, pick a type, or pick a mark. The cursor moves to the
  first match. START on the header (which costs no binding) finds the next
  match, wrapping back around to where you started.

- **JUMP TO BOX** — the BOX MENU shows all twelve boxes with their names and
  population. Pick one and jump there without a save prompt.

- **SORT** — order the current box by species ID, level (descending), name, or
  type. UNDO keeps one snapshot per box for as long as the screen is open and
  refuses if the box has changed since. The sort is stable and never reshuffles
  equal keys.

- **MARKS** — Gen 3's four marks (CIRCLE, SQUARE, TRIANGLE, HEART) now live on
  each Pokémon. Enter MARK MODE from the BOX MENU; A opens the marking window
  instead of picking the Pokémon up. Toggle each mark in the window and B
  closes it. Marks draw as small filled shapes in the corner of the cell.

- **BOX NAMES and WALLPAPERS** — give each box a custom name up to eight glyphs
  (shown in the header and JUMP TO BOX), or return to the numbered default by
  typing `BOX n`. Choose a wallpaper: PLAIN (the default), STRIPES, CHECKS,
  DOTS, WAVES, or NIGHT (a dark mode). The pattern draws behind the cells in
  both layouts, and the colour palette replaces the whole-screen base zone, so
  the header and footer stay readable. Every colour is authored in the mod —
  nothing is copied from a ROM — and PLAIN still emits exactly what 1.5.2 drew.
  Names and wallpapers travel with the save.

- **PLACE CRY** — every landing plays the Pokémon's cry. On by default, because
  it changes nothing but sound. A refused landing (full box, full party, nowhere
  to go) plays no cry, because nothing landed.

- **Fixed: Stats.ensure now called on every party landing.** The vanilla PC
  recalculates a box Pokémon's stat block when it leaves the box for the party,
  because `box_struct` carries none — a Pokémon withdrawn from an imported
  `.sav` reaches the party menu with `mon.stats` nil and the HP bar crashes. This
  screen now does the same on every path that puts a Pokémon into `save.party`.

- **Changed: UP from the top row now stops on the header.** With `CURSOR WRAP`
  on, UP from the top row moves onto the header, and UP again wraps to the
  bottom row (not back as in 1.5.2). The header is the one place you need to
  reach to use the BOX MENU and FIND NEXT, so the wrap gains a stop where
  nothing was before.

## 1.5.2 — the black screen, and a cursor you can find

- **Fixed: everything outside the cells was black**, the header and footer
  included.

  The screen emitted a palette zone per Pokémon and nothing else, so those
  were the only remapped pixels on the frame — the rest composited black,
  and text drawn in black on it simply disappeared. There is now a **base
  zone covering the whole surface**, drawn first with the per-Pokémon zones
  on top, which is exactly what `SummaryMenu` does.

  `PaletteFX.whole()` is not usable for it: that helper is hardcoded to the
  160×144 tile grid and would have covered a quarter of a BIG canvas — the
  same bug wearing a helpful-looking name. The size comes from the layout.

- **Fixed: the cursor was a hairline.** It was a one-pixel outline one
  pixel outside a cell that already has its own one-pixel outline — two
  identical shapes a pixel apart, on a 56-pixel cell. It is now four
  **corner brackets**, scaled to the cell (2px arms on CLASSIC, 4px on
  BIG), which read as a cursor at any size and leave the middle of the cell
  clear so the Pokémon is not fenced in.

## 1.5.1 — BIG was broken on a real screen

**If you are on 1.5.0 with `GRID` set to `BIG`, update.** The colours were
right; everything around them was not.

- **Fixed: the footer printed across the grid.** It was drawn at `y=132`, a
  number taken from the Game Boy screen and never adapted. On the 288-tall
  BIG canvas that is the middle of the grid, so `B:EXIT` landed on top of
  the Pokémon.

- **Fixed: palettes bled across the box.** `sgbPalettes` emitted zones for
  **both** panes at once. The box grid and the party pane overlap by
  design — only one is drawn at a time — so the party's palettes were
  painted in stripes over the box. Only the visible pane is zoned now.

- **Fixed: lines were measured against 160** even on a 320-wide surface, so
  a message was cut at nineteen glyphs with half the screen empty beside
  it.

- **Fixed: a custom sprite drew over its neighbours.** Pics come through
  `Assets.image`, which is the seam a sprite mod shadows — the README calls
  that a feature — so a 112×112 or 168×168 replacement is a thing that
  happens. The scale was a fixed 0.5/1.0, and a 2× pic overflowed a BIG
  cell by a whole cell, a 3× one by two. It is now derived from the picture
  the game actually hands over, still in whole steps so two-bit art stays
  crisp.

Every one of these is now a test: text is collected as it is drawn and
checked against the surface and against the grid rectangle, zones are
checked for overlap, and the scale is checked across seven picture sizes in
both layouts.

## 1.5.0 — the grid in colour

- **`GRID`** — `CLASSIC` (as before) or **`BIG`**.

  `BIG` asks the renderer for a **320×288** surface instead of 160×144, and
  two things follow from the one number that makes it worth doing, **56**:

  **Battle pics draw at scale 1.** A pic is 56×56 and the cell is now 56.
  Not halved, not stretched — every pixel of the sprite is one pixel of the
  canvas. It is the first time this screen has shown one undamaged.

  **Every Pokémon wears its own colours.** 56 is *seven tiles exactly*, and
  a palette zone is addressed in tiles — so each cell can carry the
  species' own palette, the same table the summary screen and the battle
  use. A Charmander is orange, a Bulbasaur green and a Gengar purple, all
  at once, in one grid. That is what Gen 3 storage looks like and what Gen
  1 never had the hardware to draw: the Game Boy could show four palettes,
  and this shows twenty-one.

  `CLASSIC` cannot do either, and the reason is the same number: a
  28-pixel cell is three and a half tiles, and half a tile cannot carry a
  zone at all.

  There is nothing to restore. `Game:draw` asks the **top state** for its
  surface every frame and passes 160×144 when the state has no opinion, so
  the moment this screen is not on top the game is back on the Game Boy
  canvas — no enter hook, no exit hook, no way to leave the rest of the
  game wearing a canvas it did not ask for.

  **What it does not buy:** sharper Pokémon. The sprites are the ROM's own
  art and cannot be redrawn, so `BIG` buys *room and colour*, not detail.

## 1.4.0

- **`BOX HEALS`** (off) — close the box screen and everything in storage is
  rested: full HP, status cleared, every move's PP back.

  It is the Pokémon Centre's own routine rather than an imitation.
  `Pokemon.heal` is what `engine/events/heal_party.asm` `HealParty` does,
  PP-Up bonus included, and the nurse calls that same function — storage
  that quietly healed a differently-shaped amount would be worse than
  storage that did not heal at all.

  **Once, on closing, not on each placement.** Healing per move would have
  meant deciding what a move even is: a deposit heals, but a swap is a
  deposit and a withdrawal at the same time, and dragging a Pokémon between
  two box slots is neither. `StateStack` calls `exit()` on pop and only on
  pop — opening the summary on top of the screen does not fire it — so "the
  player is done with the boxes" is something the engine already tells us.

  **Every box, not only the open one.** One put away in box 3 an hour ago is
  as deposited as one dropped a second ago, and *"rested unless you happened
  to be looking at that box when you left"* is not a rule anybody could hold
  in their head.

  The party is left alone. Not to police anything — you can deposit six and
  take them straight back — but because the party is the half of this screen
  that is not storage, and a screen that rested your active six for opening
  and closing it would be a Centre with extra steps.

  Off by default: free healing is an economy change, not a convenience. What
  stops being needed is Potions and trips to town.

## 1.3.0

### Changed

- **START opens the summary; B goes back.** The two have swapped.

  B now means back and only back — the convention every other screen in this
  game follows — and shelving a carried Pokémon first, so it is never
  dropped out of the save. Because the way out no longer disappears on any
  cell, START is free to be the summary.

  1.2.0 had it the other way round and had to work around itself: B was the
  summary over a Pokémon and the exit over an empty cell, which meant a full
  box — where every cell holds one — had no exit at all, so START had to
  carry it.

## 1.2.1

### Added

- **In-game updates.** The manifest now declares its `github` repo, which is
  what the launcher's updater reads and what the "Find mods" tab installs
  from. Releases are named `gen3_box-<version>.zip`, the exact name
  `ModUpdate.pickZipAsset` prefers — a test asserts the manifest and that
  file name still agree, because the two drifting apart would silently
  demote the updater to "grab whatever zip is attached".

## 1.2.0

### Added

- **B over a Pokémon opens its summary.** The same screen the rest of the
  game uses, which recalculates a box mon's stat block on the way in
  because the box struct carries none — so a Pokémon that has never been in
  your party still shows real numbers.

### Fixed

- **The footer ran off the right-hand edge.** Every glyph in this font
  advances 8 pixels and the screen is 160 wide, so a line has room for
  nineteen of them. The `SELECT:PARTY START:BOX` hint was twenty-two — 176
  pixels — and the tail was simply off the screen. The hints are short now,
  and nothing is drawn without being measured against the screen first. A
  test collects every line the screen draws, in six different states, and
  fails if any of them passes 160 pixels.

- **A Pokémon whose species is no longer installed crashed the screen.** A
  save written while a species-adding mod was enabled still names those
  species after it is turned off; the name lookup assumed the record was
  always there. It falls back to the raw id now.

### Changed

- **START closes the screen; the boxes are changed by walking off the left
  or right edge**, the way Ruby's L/R do. START had to stop being "next
  box": with B over a Pokémon meaning STATS, a full box — where every cell
  holds one — would otherwise have had no way out at all.

## 1.1.0

### Added

- **The Pokémon Center PC opens it too.** A BOXES row is inserted right under
  the box PC's own row, through the engine's `ui.pc.items` hook.

  That row is labelled "SOMEONE'S PC" until you meet Bill and "BILL'S PC"
  after, so anchoring on one label alone would have silently stopped working
  halfway through the game. Both are tried, and an unrecognised menu puts the
  row at the front rather than dropping it.

- **OPEN FROM**, choosing where it is reachable: `START+PC`, `START` or `PC`.
  Read per menu, so changing it takes effect on the next menu that opens
  rather than the next boot.

## 1.0.0

- First release. A 5x4 grid storage screen with a pick-up/put-down cursor,
  box switching on START, and a party pane on SELECT.
