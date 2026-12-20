-- Every drawn scene by its pattern name; a scene is a function of the brushes
return function(mod, lib)
  local brushes = lib("gen12/brushes")
  local scenes = {
    SEA = lib("gen12/scenes/sea"),
    FOREST = lib("gen12/scenes/forest"),
    SKY = lib("gen12/scenes/sky"),
    CAVE = lib("gen12/scenes/cave"),
    CITY = lib("gen12/scenes/city"),
    SNOW = lib("gen12/scenes/snow"),
    NIGHT = lib("gen12/scenes/night"),
    DESERT = lib("gen12/scenes/desert"),
    VOLCANO = lib("gen12/scenes/volcano"),
    SPACE = lib("gen12/scenes/space"),
    SAKURA = lib("gen12/scenes/sakura"),
    AURORA = lib("gen12/scenes/aurora"),
    STORM = lib("gen12/scenes/storm"),
    CIRCUIT = lib("gen12/scenes/circuit"),
    TRAIN = lib("gen12/scenes/train"),
    CASTLE = lib("gen12/scenes/castle"),
  }
  local nineties = lib("gen12/scenes/nineties")
  scenes["90S"] = nineties.memphis
  scenes["90S_PRISM"] = nineties.prism

  local function drawPattern(paper, w, h, t)
    local b = brushes.new(paper, w, h, t)
    b.rect(1, 1, 0, 0, w, h)
    local scene = scenes[paper.pattern]
    if scene then scene(b) end
    love.graphics.setColor(0, 0, 0, 1)
  end

  return { drawPattern = drawPattern }
end
