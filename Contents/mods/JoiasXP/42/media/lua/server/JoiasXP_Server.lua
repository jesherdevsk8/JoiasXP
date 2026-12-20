-- JoiasXP - servidor (no solo roda local)
if isClient() then return end

local JXP = require "JoiasXP_Shared"

local function sendResult(player, command, args)
    if isServer() then
        sendServerCommand(player, JXP.MODULE, command, args or {})
    else
        -- solo: sendServerCommand nao entrega nada
        triggerEvent("OnServerCommand", JXP.MODULE, command, args or {})
    end
end

local function removeItems(player, items)
    local inv = player:getInventory()
    local list = ArrayList.new()
    for i = 1, #items do
        inv:Remove(items[i])
        list:add(items[i])
    end
    if isServer() and list:size() > 0 then sendRemoveItemsFromContainer(inv, list) end
end

local function setupPill(pill, perk, player)
    local md = pill:getModData()
    md[JXP.KEY_PERK] = perk and perk:getId() or nil
    JXP.setOwner(md, player)
end

local function sendError(player, code, arg)
    sendResult(player, "error", { code = code, arg = arg })
end

local function hotSave(player)
    if player.flagForHotSave then player:flagForHotSave() end
end

JXP_Server = {}

function JXP_Server.trade(player, itemIds)
    if not player or not JXP.isEnabled() then return end
    local found = JXP.itemsFromIds(player, JXP.sanitizeIds(itemIds, JXP.TRADE_BATCH))

    local code, arg = JXP.checkTrade(player, found)
    if code then return sendError(player, code, arg) end
    local list, total = JXP.filterJewels(player, found)
    local pay, pills = JXP.planTrade(list, total)
    if not pay then return sendError(player, "not_enough", "1") end

    removeItems(player, pay)

    -- ID do personagem nao chegou do cliente: cria aqui e avisa o cliente
    local charID, created = JXP.ensureCharID(player)
    if created then sendResult(player, "char_id", { id = charID }) end

    local inv = player:getInventory()
    local added = inv:AddItems(JXP.PILL_TYPE, pills)
    local perks, weight = JXP.candidatePerks(player)
    for i = 0, added:size() - 1 do
        setupPill(added:get(i), JXP.rollFrom(perks, weight), player)
    end
    if isServer() and added:size() > 0 then sendAddItemsToContainer(inv, added) end
    hotSave(player)

    sendResult(player, "trade_ok", { pills = added:size(), spent = #pay })
end

-- Mesma regra do IsoGameCharacter.autoDrink(): no servidor vale a opcao do jogador,
-- e o jogo so bebe sozinho de agua pura (isWaterOnlySource).
local function gameQuenches(player, drink)
    local on
    if isServer() then on = player.getAutoDrink ~= nil and player:getAutoDrink()
    else on = getCore():getOptionAutoDrink() end
    if not on then return false end
    local ok, water = pcall(function() return drink:isWaterOnlySource() end)
    return ok and water
end

-- Se o auto-beber do jogo nao cuida dessa bebida, o gole mata a sede (DrinkFluid recebe fracao, nao litros).
local function sip(player, drink)
    local before = JXP.drinkAmount(drink)
    if before > 0 and not gameQuenches(player, drink) then
        pcall(function() player:DrinkFluid(drink, math.min(1, JXP.WATER_SIP / before)) end)
    end
    if JXP.drinkAmount(drink) > before - JXP.WATER_SIP / 2 then
        drink:getFluidContainer():removeFluid(JXP.WATER_SIP, false)
    end
end

function JXP_Server.usePills(player, itemIds)
    if not player or not JXP.isEnabled() then return end
    local found = JXP.itemsFromIds(player, JXP.sanitizeIds(itemIds, JXP.PILL_BATCH))
    if #found == 0 then return sendError(player, "not_found") end

    local code, arg = JXP.checkPillPlayer(player)
    if code then return sendError(player, code, arg) end

    local xp = player:getXp()
    local gains, used, touched = {}, {}, {}
    local drink, firstError = JXP.findWater(player), nil
    for i = 1, #found do
        local item = found[i]
        local itemCode = JXP.checkPillItem(player, item)
        if itemCode then
            firstError = firstError or itemCode
        else
            if drink and JXP.drinkAmount(drink) + JXP.SIP_EPS < JXP.WATER_SIP then drink = JXP.findWater(player) end
            if not drink then firstError = firstError or "no_water"; break end

            -- habilidade ja no 10: sorteia outra
            local perk = JXP.pillPerk(item)
            if not perk or player:getPerkLevel(perk) >= JXP.MAX_LEVEL then
                perk = JXP.rollPerk(player)
            end
            if not perk then firstError = firstError or "all_max"; break end

            sip(player, drink)
            touched[drink] = true
            local before = xp:getXP(perk) or 0
            addXpNoMultiplier(player, perk, JXP.pillXP(perk, player:getPerkLevel(perk)))
            local id = perk:getId()
            gains[id] = (gains[id] or 0) + math.floor((xp:getXP(perk) or before) - before)
            used[#used + 1] = item
        end
    end

    removeItems(player, used)
    if isServer() then
        for item in pairs(touched) do sendItemStats(item) end
    end
    if #used > 0 then
        hotSave(player)
        sendResult(player, "pill_ok", { gains = gains, count = #used })
    end
    if firstError then sendError(player, firstError) end
end

-- joia extra ao matar zumbi
local DROP_POOL = {
    "Base.Ring_Right_RingFinger_Silver", "Base.Ring_Left_RingFinger_Gold",
    "Base.Ring_Right_MiddleFinger_SilverDiamond", "Base.Ring_Left_MiddleFinger_GoldRuby",
    "Base.Necklace_Silver", "Base.Necklace_Gold", "Base.Necklace_Pearl", "Base.Necklace_GoldDiamond",
    "Base.Earring_Stud_Silver", "Base.Earring_Stud_Gold", "Base.Earring_Pearl",
    "Base.Bracelet_ChainRightSilver", "Base.Bracelet_BangleLeftGold", "Base.Locket",
}

local function onZombieDead(zombie)
    local chance = tonumber(JXP.opt("ZombieDropChance")) or 0
    if chance <= 0 or not zombie or not JXP.isEnabled() then return end
    if ZombRand(1000) >= chance then return end
    local inv = zombie:getInventory()
    if inv then
        inv:AddItem(DROP_POOL[ZombRand(#DROP_POOL) + 1])
    end
end

Events.OnZombieDead.Add(onZombieDead)
