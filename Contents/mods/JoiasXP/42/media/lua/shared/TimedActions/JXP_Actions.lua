-- JoiasXP - acoes com barra. No MP o complete() roda no servidor.
-- O campo itemIds precisa ter o mesmo nome do parametro de new() para a acao ser recriada la.
-- isValid() roda a cada tick: so confere o barato.
-- new() tambem roda no servidor: a lista e cortada ali, antes de qualquer laco.
require "TimedActions/ISBaseTimedAction"
local JXP = require "JoiasXP_Shared"

-- Barra de progresso na linha do item no inventario (como o vanilla).
local function jobItems(character, ids)
    local inv, out = character:getInventory(), {}
    for _, id in ipairs(ids or {}) do
        local item = inv:getItemById(id)
        if item then out[#out + 1] = item end
    end
    return out
end

local function setJob(items, jobType, delta)
    for i = 1, #(items or {}) do
        if jobType then items[i]:setJobType(jobType) end
        items[i]:setJobDelta(delta)
    end
end

JXP_TradeAction = ISBaseTimedAction:derive("JXP_TradeAction")
JXP_TradeAction.BASE_TIME = 60     -- 60 = 1s
JXP_TradeAction.PER_JEWEL = 4
JXP_TradeAction.MAX_TIME = 240

function JXP_TradeAction:isValid()
    return JXP.hasAnyId(self.character, self.itemIds, JXP.TRADE_BATCH)
end

function JXP_TradeAction:update()
    setJob(self.jobItems, nil, self:getJobDelta())
end

function JXP_TradeAction:start()
    self:setActionAnim(CharacterActionAnims.Craft)
    self.jobItems = jobItems(self.character, self.itemIds)
    setJob(self.jobItems, getText("IGUI_JXP_TT_Title"), 0.0)
end

function JXP_TradeAction:stop()
    setJob(self.jobItems, nil, 0.0)
    ISBaseTimedAction.stop(self)
end

function JXP_TradeAction:perform()
    setJob(self.jobItems, nil, 0.0)
    ISBaseTimedAction.perform(self)
end

function JXP_TradeAction:complete()
    if JXP_Server and JXP_Server.trade then
        JXP_Server.trade(self.character, self.itemIds)
    end
    return true
end

function JXP_TradeAction:getDuration()
    if self.character:isTimedActionInstant() then return 1 end
    local n = math.min(#self.itemIds, JXP.TRADE_BATCH)
    return math.min(self.MAX_TIME, self.BASE_TIME + self.PER_JEWEL * n)
end

function JXP_TradeAction:new(character, itemIds)
    local o = ISBaseTimedAction.new(self, character)
    o.itemIds = JXP.sanitizeIds(itemIds, JXP.TRADE_BATCH)
    o.stopOnWalk = true
    o.stopOnRun = true
    o.maxTime = o:getDuration()
    return o
end

JXP_PillAction = ISBaseTimedAction:derive("JXP_PillAction")
JXP_PillAction.DURATION = 180
JXP_PillAction.PER_EXTRA = 6
JXP_PillAction.MAX_TIME = 360

function JXP_PillAction:isValid()
    return JXP.hasAnyId(self.character, self.itemIds, JXP.PILL_BATCH)
end

-- Animacao de beber do vanilla (ISDrinkFluidAction), com a bebida na mao.
function JXP_PillAction:start()
    local drink = JXP.findWater(self.character)
    if drink then
        local eatType = drink:getEatType()
        self:setAnimVariable("FoodType", eatType or "bottle")
        if eatType == "Pot" or eatType == "PotForged" then
            self:setOverrideHandModels(drink, nil)
        else
            self:setOverrideHandModels(nil, drink)
        end
        self:setActionAnim(CharacterActionAnims.Drink)
    else
        local first = self.itemIds and self.itemIds[1]
        local item = first and self.character:getInventory():getItemById(first)
        if item then self:setOverrideHandModels(nil, item) end
        self:setActionAnim(CharacterActionAnims.TakePills)
    end
    self.jobItems = jobItems(self.character, self.itemIds)
    setJob(self.jobItems, getText("ContextMenu_Take_pills"), 0.0)
end

function JXP_PillAction:update()
    setJob(self.jobItems, nil, self:getJobDelta())
end

function JXP_PillAction:stop()
    setJob(self.jobItems, nil, 0.0)
    ISBaseTimedAction.stop(self)
end

function JXP_PillAction:perform()
    setJob(self.jobItems, nil, 0.0)
    ISBaseTimedAction.perform(self)
end

function JXP_PillAction:complete()
    if JXP_Server and JXP_Server.usePills then
        JXP_Server.usePills(self.character, self.itemIds)
    end
    return true
end

function JXP_PillAction:getDuration()
    if self.character:isTimedActionInstant() then return 1 end
    local n = math.min(#self.itemIds, JXP.PILL_BATCH)
    return math.min(self.MAX_TIME, self.DURATION + self.PER_EXTRA * math.max(0, n - 1))
end

function JXP_PillAction:new(character, itemIds)
    local o = ISBaseTimedAction.new(self, character)
    o.itemIds = JXP.sanitizeIds(itemIds, JXP.PILL_BATCH)
    o.stopOnWalk = false
    o.stopOnRun = true
    o.maxTime = o:getDuration()
    return o
end
