-- JoiasXP - cliente: confere as regras no clique e avisa na hora; o servidor confere de novo.
local JXP = require "JoiasXP_Shared"

local function warn(player, code, arg)
    local msg = JXP.message(code, arg)
    if msg then player:Say(msg) end
end

local function idsOf(items)
    local ids = {}
    for i = 1, #items do ids[i] = items[i]:getID() end
    return ids
end

local function onTrade(player, jewels)
    -- corta antes de ordenar: troca as mesmas joias que o menu contou
    local firsts = JXP.firstJewels(player, jewels, JXP.MAX_TRADE)
    if #firsts > 0 then jewels = firsts end
    local code, arg = JXP.checkTrade(player, jewels)
    if code then return warn(player, code, arg) end
    local list = JXP.filterJewels(player, jewels)
    for _, batch in ipairs(JXP.batches(list, JXP.TRADE_BATCH)) do
        for i = 1, #batch do
            ISInventoryPaneContextMenu.transferIfNeeded(player, batch[i])
        end
        ISTimedActionQueue.add(JXP_TradeAction:new(player, idsOf(batch)))
    end
end

local function hasSip(item) return JXP.sipsIn(item) > 0 end

-- Bebida nos containers da janela de saque (a que tem mais goles).
local function findNearbyDrink(player)
    local loot = getPlayerLoot(player:getPlayerNum())
    local pages = loot and loot.inventoryPane and loot.inventoryPane.inventoryPage
    if not pages or not pages.backpacks then return nil end
    local best, bestSips = nil, 0
    for _, v in ipairs(pages.backpacks) do
        local cont = v.inventory
        local parent = cont and cont:getParent()
        local locked = instanceof(parent, "IsoThumpable") and parent:isLockedToCharacter(player)
        if cont and not locked then
            local drinks = cont:getAllEvalRecurse(hasSip)
            for i = 0, drinks:size() - 1 do
                local sips = JXP.sipsIn(drinks:get(i))
                if sips > bestSips then best, bestSips = drinks:get(i), sips end
            end
        end
    end
    return best, bestSips
end

-- Sem bebida no inventario: pega uma de perto, toma e devolve.
local function onTakePills(player, pills)
    if #JXP.candidatePerks(player) == 0 then return warn(player, "all_max") end

    local mine, firstCode = {}, nil
    local cap = JXP.PILL_BATCH * JXP.MAX_BATCHES
    for i = 1, #pills do
        if #mine >= cap then break end
        local code = JXP.checkPillItem(player, pills[i])
        if code then firstCode = firstCode or code else mine[#mine + 1] = pills[i] end
    end
    if #mine == 0 then return warn(player, firstCode or "not_found") end

    local sips = JXP.waterSips(player)
    local borrowed = nil
    if sips < #mine then
        local drink, extra = findNearbyDrink(player)
        if drink then borrowed, sips = drink, sips + extra end
    end
    if sips <= 0 then return warn(player, "no_water") end
    if sips < #mine then
        -- toma so o que a bebida cobre, sem aviso (assustava como erro)
        local cut = {}
        for i = 1, sips do cut[i] = mine[i] end
        mine = cut
    end

    local origin = borrowed and borrowed:getContainer()
    if borrowed then
        ISTimedActionQueue.add(ISInventoryTransferUtil.newInventoryTransferAction(
            player, borrowed, origin, player:getInventory(), nil))
    end
    for _, batch in ipairs(JXP.batches(mine, JXP.PILL_BATCH)) do
        for i = 1, #batch do
            ISInventoryPaneContextMenu.transferIfNeeded(player, batch[i])
        end
        ISTimedActionQueue.add(JXP_PillAction:new(player, idsOf(batch)))
    end
    if borrowed then
        ISCraftingUI.ReturnItemToContainer(player, borrowed, origin)
    end

    if firstCode then warn(player, firstCode) end
end

-- Mostra so o que um clique troca (no maximo JXP.MAX_TRADE joias).
local function tradeTooltip(count, total)
    local tip = ISInventoryPaneContextMenu.addToolTip()
    tip:setName(getText("IGUI_JXP_TT_Title"))
    tip.description = getText("IGUI_JXP_TT_Selected", tostring(count), tostring(total))
        .. " <LINE> " .. getText("IGUI_JXP_TT_Values",
            tostring(JXP.GEM_VALUE), tostring(JXP.GOLD_VALUE), tostring(JXP.SILVER_VALUE))
        .. " <LINE> " .. getText("IGUI_JXP_TT_Cost", tostring(JXP.tradeCost()))
        .. " <LINE> " .. getText("IGUI_JXP_TT_NotWorn")
        .. " <LINE> " .. getText("IGUI_JXP_TT_OwnerOnly")
    return tip
end

local function addTradeOption(context, player, label, jewels, count, total)
    local option = context:addOption(getText(label, tostring(JXP.pillsFor(total))), player, onTrade, jewels)
    option.toolTip = tradeTooltip(count, total)
end

local function onFillInventoryObjectContextMenu(playerNum, context, items)
    if not context or not JXP.isEnabled() then return end
    local player = getSpecificPlayer(playerNum)
    if not player then return end
    local actualItems = ISInventoryPane.getActualItems(items)
    if not actualItems then return end

    -- Para de juntar no limite de um clique: selecoes enormes nao travam o menu.
    local maxPills = JXP.PILL_BATCH * JXP.MAX_BATCHES
    local pills, jewels, blocked = {}, {}, nil
    for i = 1, #actualItems do
        if #jewels >= JXP.MAX_TRADE and #pills >= maxPills then break end
        local item = actualItems[i]
        local t = item:getFullType()
        if t == JXP.PILL_TYPE then
            if #pills < maxPills then pills[#pills + 1] = item end
        elseif #jewels < JXP.MAX_TRADE and JXP.jewelValueOfType(t) > 0 then
            if JXP.isTradeableJewel(player, item) then
                jewels[#jewels + 1] = item
            elseif not blocked then
                blocked = item
            end
        end
    end
    -- so joias vestidas/favoritadas: mostra a opcao para o clique avisar o motivo
    if #jewels == 0 and blocked then jewels[1] = blocked end

    local pillOption = nil
    if #pills == 1 then
        local perk = JXP.pillPerk(pills[1])
        local label = perk and getText("IGUI_JXP_OptTakePillSkill", JXP.perkName(perk))
            or getText("IGUI_JXP_OptTakePill")
        pillOption = context:addOption(label, player, onTakePills, pills)
    elseif #pills > 1 then
        pillOption = context:addOption(getText("IGUI_JXP_OptTakePills", tostring(#pills)), player, onTakePills, pills)
    end
    if pillOption and JXP.waterSips(player) <= 0 and not findNearbyDrink(player) then
        pillOption.notAvailable = true
        local tip = ISInventoryPaneContextMenu.addToolTip()
        tip.description = " <RGB:1,0.3,0.3> " .. getText("IGUI_JXP_TT_NeedWater")
        pillOption.toolTip = tip
    end

    if #jewels > 0 then
        local count = (jewels[1] == blocked) and 0 or #jewels
        local total = (count > 0) and JXP.sumValues(jewels) or 0
        addTradeOption(context, player, "IGUI_JXP_OptTradeSelected", jewels, count, total)
        local all = JXP.inventoryJewels(player, JXP.MAX_TRADE)
        if #all > count then
            addTradeOption(context, player, "IGUI_JXP_OptTradeAll", all, #all, JXP.sumValues(all))
        end
    end
end

local function onServerCommand(module, command, args)
    if module ~= JXP.MODULE then return end
    local player = getPlayer()
    if not player then return end

    if command == "trade_ok" then
        HaloTextHelper.addGoodText(player,
            getText("IGUI_JXP_GotPills", tostring(math.floor(tonumber(args and args.pills) or 0))))
    elseif command == "pill_ok" then
        for id, gained in pairs(type(args and args.gains) == "table" and args.gains or {}) do
            HaloTextHelper.addGoodText(player, getText("IGUI_JXP_Gained",
                tostring(math.floor(tonumber(gained) or 0)), JXP.perkName(Perks.FromString(id))))
        end
    elseif command == "char_id" then
        if args and type(args.id) == "string" then
            player:getModData()[JXP.KEY_PLAYER_CHAR] = args.id
        end
    elseif command == "error" then
        warn(player, args and args.code, args and args.arg)
    end
    player:getInventory():setDrawDirty(true)
end

-- O cliente cria o ID do personagem e envia ao servidor (como no SimpleSkillJournal).
local function onCreatePlayer(playerNum, player)
    if not player then return end
    local _, created = JXP.ensureCharID(player)
    if created and isClient() and player.transmitModData then
        player:transmitModData()
    end
end

Events.OnCreatePlayer.Add(onCreatePlayer)
Events.OnFillInventoryObjectContextMenu.Add(onFillInventoryObjectContextMenu)
Events.OnServerCommand.Add(onServerCommand)
