-- JoiasXP - acoes com barra. No MP o complete() roda no servidor.
-- O campo itemIds precisa ter o mesmo nome do parametro de new() para a acao ser recriada la.
-- isValid() roda a cada tick: so confere o barato.
-- new() tambem roda no servidor: a lista e cortada ali, antes de qualquer laco.
require "TimedActions/ISBaseTimedAction"
local JXP = require "JoiasXP_Shared"

JXP_TradeAction = ISBaseTimedAction:derive("JXP_TradeAction")
JXP_TradeAction.BASE_TIME = 60     -- 60 = 1s
JXP_TradeAction.PER_JEWEL = 4
JXP_TradeAction.MAX_TIME = 240

function JXP_TradeAction:isValid()
    return JXP.hasAnyId(self.character, self.itemIds, JXP.TRADE_BATCH)
end

function JXP_TradeAction:start()
    self:setActionAnim(CharacterActionAnims.Craft)
end

function JXP_TradeAction:stop()
    ISBaseTimedAction.stop(self)
end

function JXP_TradeAction:perform()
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

function JXP_PillAction:start()
    local first = self.itemIds and self.itemIds[1]
    local item = first and self.character:getInventory():getItemById(first)
    if item then self:setOverrideHandModels(nil, item) end
    self:setActionAnim(CharacterActionAnims.TakePills)
end

function JXP_PillAction:stop()
    ISBaseTimedAction.stop(self)
end

function JXP_PillAction:perform()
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
