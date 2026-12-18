-- JoiasXP - regras compartilhadas
local JXP = {}

JXP.MODULE = "JoiasXP"
JXP.PILL_TYPE = "Base.JXP_XPPill"
JXP.KEY_PERK = "JXP_Perk"
JXP.KEY_OWNER = "JXP_Owner"            -- username (exibicao + MP)
JXP.KEY_OWNER_STEAM = "JXP_OwnerSteam"
JXP.KEY_OWNER_CHAR = "JXP_OwnerChar"
JXP.KEY_PLAYER_CHAR = "JXP_CharID"     -- modData do jogador; personagem novo = ID novo
JXP.MAX_LEVEL = 10

-- Limites contra quantidades absurdas: itens por barra e barras por clique.
JXP.TRADE_BATCH = 50
JXP.PILL_BATCH = 25
JXP.MAX_BATCHES = 10
JXP.MAX_TRADE = JXP.TRADE_BATCH * JXP.MAX_BATCHES   -- joias por clique

function JXP.sanitizeIds(ids, max)
    local out, seen, scanned = {}, {}, 0
    if type(ids) ~= "table" then return out end
    for _, id in pairs(ids) do
        scanned = scanned + 1
        if scanned > max * 2 then break end
        local n = tonumber(id)
        if n and not seen[n] then
            seen[n] = true
            out[#out + 1] = n
            if #out >= max then break end
        end
    end
    return out
end

-- getItemById tambem procura dentro de mochilas, mas Remove() nao: aceitar item de mochila
-- daria pilula/XP sem gastar nada. So vale o que esta direto no inventario principal.
function JXP.itemsFromIds(player, ids)
    local inv, items = player:getInventory(), {}
    for i = 1, #ids do
        local item = inv:getItemById(ids[i])
        if item and item:getContainer() == inv then items[#items + 1] = item end
    end
    return items
end

function JXP.hasAnyId(player, ids, max)
    local inv, scanned = player:getInventory(), 0
    for _, id in pairs(type(ids) == "table" and ids or {}) do
        scanned = scanned + 1
        if scanned > max then break end
        if tonumber(id) and inv:containsID(tonumber(id)) then return true end
    end
    return false
end

function JXP.batches(list, size)
    local out = {}
    for i = 1, #list, size do
        if #out >= JXP.MAX_BATCHES then break end
        local b = {}
        for j = i, math.min(i + size - 1, #list) do b[#b + 1] = list[j] end
        out[#out + 1] = b
    end
    return out
end

-- So MP; no solo apenas em -debug.
function JXP.isEnabled()
    return isClient() or isServer() or isDebugEnabled()
end

JXP.MESSAGES = {
    not_enough = true, worn = true, all_max = true, not_found = true,
    not_owner = true, no_water = true,
}

function JXP.message(code, ...)
    if not code or not JXP.MESSAGES[code] then return nil end
    if select("#", ...) == 0 or (...) == nil then return getText("IGUI_JXP_Msg_" .. code) end
    return getText("IGUI_JXP_Msg_" .. code, ...)
end

function JXP.perkName(perk)
    if perk and perk:getParent() ~= Perks.None then return perk:getName() end
    return "?"
end

local DEFAULTS = {
    TradeCost = 6,           -- divide 1, 2 e 3: joias de um tipo nao sobram ponto
    PillXPMode = 1,          -- 1 = XP fixa, 2 = % do proximo nivel (fixa: nivel alto fica lento como no vanilla)
    PillXPPercent = 10,
    PillXPFixed = 25,        -- horda de 4000 zumbis ~ +2 niveis espalhados
    WeightExponent = 2.0,
    BonusSkills = "Sprinting;Lightfoot;Nimble;Sneak;Fitness;Strength;Glassmaking",
    BonusMultiplier = 2.0,
    ExcludedSkills = "",
    ZombieDropChance = 20,   -- em 1000
}

function JXP.opt(name)
    local sv = SandboxVars and SandboxVars.JoiasXP
    local v = sv and sv[name]
    if v == nil then return DEFAULTS[name] end
    return v
end

local function parseSet(str)
    local set = {}
    if type(str) ~= "string" then return set end
    for id in string.gmatch(str, "[^;,%s]+") do
        set[id] = true
    end
    return set
end

-- Valor pelo nome do item: pedra 3, ouro 2, prata 1, o resto 0.
local PREFIXES = { "Ring_", "Necklace", "Earring_", "Bracelet_", "NoseRing_", "NoseStud_", "BellyButton_", "Locket" }
local GEMS = { "Diamond", "Ruby", "Emerald", "Sapphire", "Pearl", "Amethyst" }
local GOLD = { "Gold", "Signet", "Locket" }
local SILVER = { "Silver", "Amber" }

JXP.GEM_VALUE, JXP.GOLD_VALUE, JXP.SILVER_VALUE = 3, 2, 1

local function hasAny(str, list)
    for i = 1, #list do
        if string.find(str, list[i], 1, true) then return true end
    end
    return false
end

local function startsWithAny(str, list)
    for i = 1, #list do
        if string.sub(str, 1, #list[i]) == list[i] then return true end
    end
    return false
end

local valueCache = {}
function JXP.jewelValueOfType(fullType)
    local cached = valueCache[fullType]
    if cached then return cached end
    local value = 0
    if string.sub(fullType, 1, 5) == "Base." then
        local t = string.sub(fullType, 6)
        if startsWithAny(t, PREFIXES) then
            if hasAny(t, GEMS) then value = JXP.GEM_VALUE
            elseif hasAny(t, GOLD) then value = JXP.GOLD_VALUE
            elseif hasAny(t, SILVER) then value = JXP.SILVER_VALUE end
        end
    end
    valueCache[fullType] = value
    return value
end

function JXP.jewelValue(item)
    if not item or not item.getFullType then return 0 end
    return JXP.jewelValueOfType(item:getFullType())
end

function JXP.isTradeableJewel(player, item)
    if JXP.jewelValue(item) <= 0 then return false end
    if player:isEquipped(item) or player:isEquippedClothing(item) then return false end
    if item.isFavorite and item:isFavorite() then return false end
    return true
end

local function byValue(a, b) return JXP.jewelValue(a) < JXP.jewelValue(b) end

function JXP.filterJewels(player, items)
    local list, total, seen = {}, 0, {}
    for i = 1, #items do
        local item = items[i]
        if item and not seen[item] and JXP.isTradeableJewel(player, item) then
            seen[item] = true
            list[#list + 1] = item
            total = total + JXP.jewelValue(item)
        end
    end
    table.sort(list, byValue)
    return list, total
end

function JXP.sumValues(list)
    local total = 0
    for i = 1, #list do total = total + JXP.jewelValue(list[i]) end
    return total
end

-- Joias trocaveis do inventario principal, ate max (o menu nao precisa de mais).
function JXP.inventoryJewels(player, max)
    local out = {}
    local items = player:getInventory():getItems()
    for i = 0, items:size() - 1 do
        if #out >= max then break end
        local item = items:get(i)
        if JXP.isTradeableJewel(player, item) then out[#out + 1] = item end
    end
    return out
end

-- As primeiras joias trocaveis, ate o limite de um clique (mesma conta do menu).
function JXP.firstJewels(player, items, max)
    local out = {}
    for i = 1, #items do
        if #out >= max then break end
        local item = items[i]
        if item and JXP.isTradeableJewel(player, item) then out[#out + 1] = item end
    end
    return out
end

function JXP.tradeCost()
    return math.max(1, math.floor(tonumber(JXP.opt("TradeCost")) or 6))
end

function JXP.pillsFor(total)
    return math.floor(total / JXP.tradeCost())
end

-- Gasta as mais baratas primeiro; o que sobra fica com o jogador.
function JXP.planTrade(list, total)
    local cost = JXP.tradeCost()
    local need = JXP.pillsFor(total) * cost
    if need <= 0 then return nil end
    local pay, sum = {}, 0
    for i = 1, #list do
        if sum >= need then break end
        pay[#pay + 1] = list[i]
        sum = sum + JXP.jewelValue(list[i])
    end
    return pay, math.floor(sum / cost)
end

function JXP.isSinglePlayer()
    return not isServer() and not isClient()
end

function JXP.steamID(player)
    local ok, raw = pcall(function() return player:getSteamID() end)
    if not ok or raw == nil then return "" end
    if type(raw) == "string" then return raw end
    local n = tonumber(raw)
    return n and string.format("%.0f", n) or tostring(raw)
end

function JXP.getCharID(player)
    local id = player:getModData()[JXP.KEY_PLAYER_CHAR]
    if type(id) == "string" and id ~= "" then return id end
    return nil
end

function JXP.ensureCharID(player)
    local id = JXP.getCharID(player)
    if id then return id, false end
    id = tostring(getTimestampMs()) .. "-" .. tostring(ZombRand(1000000))
    player:getModData()[JXP.KEY_PLAYER_CHAR] = id
    return id, true
end

function JXP.setOwner(md, player)
    md[JXP.KEY_OWNER] = player:getUsername()
    md[JXP.KEY_OWNER_STEAM] = JXP.steamID(player)
    md[JXP.KEY_OWNER_CHAR] = JXP.ensureCharID(player)
end

-- Peso = (10 - nivel) ^ expoente (x bonus).
function JXP.candidatePerks(player)
    local excluded = parseSet(JXP.opt("ExcludedSkills"))
    local bonus = parseSet(JXP.opt("BonusSkills"))
    local k = tonumber(JXP.opt("WeightExponent")) or 2
    local mult = tonumber(JXP.opt("BonusMultiplier")) or 1
    local list, total = {}, 0
    for i = 0, Perks.getMaxIndex() - 1 do
        local perk = Perks.fromIndex(i)
        if perk and perk:getParent() ~= Perks.None and not excluded[perk:getId()] then
            local level = player:getPerkLevel(perk)
            if level < JXP.MAX_LEVEL then
                local w = (JXP.MAX_LEVEL - level) ^ k
                if bonus[perk:getId()] then w = w * mult end
                list[#list + 1] = { perk = perk, level = level, weight = w }
                total = total + w
            end
        end
    end
    return list, total
end

function JXP.rollFrom(list, total)
    if #list == 0 or total <= 0 then return nil end
    local r = (ZombRand(1000000) / 1000000) * total
    for i = 1, #list do
        r = r - list[i].weight
        if r < 0 then return list[i].perk end
    end
    return list[#list].perk
end

function JXP.rollPerk(player)
    return JXP.rollFrom(JXP.candidatePerks(player))
end

function JXP.isPill(item)
    return item ~= nil and item.getFullType ~= nil and item:getFullType() == JXP.PILL_TYPE
end

function JXP.pillPerk(item)
    local id = item:getModData()[JXP.KEY_PERK]
    if type(id) ~= "string" or id == "" then return nil end
    local perk = Perks.FromString(id)
    if not perk or perk:getParent() == Perks.None then return nil end
    return perk
end

function JXP.pillOwner(item)
    local owner = item:getModData()[JXP.KEY_OWNER]
    if type(owner) ~= "string" or owner == "" then return nil end
    return owner
end

-- Dono = conta (Steam + username no MP) e o mesmo personagem. Sem dono (debug): qualquer um.
function JXP.isPillOwner(player, item)
    local md = item:getModData()
    if not JXP.pillOwner(item) and not md[JXP.KEY_OWNER_CHAR] then return true end
    if md[JXP.KEY_OWNER_CHAR] ~= JXP.getCharID(player) then return false end
    if (md[JXP.KEY_OWNER_STEAM] or "") ~= JXP.steamID(player) then return false end
    if JXP.isSinglePlayer() then return true end
    return md[JXP.KEY_OWNER] == player:getUsername()
end

-- Bebidas aceitas: tipos de fluido do B42 (media/scripts, "fluid <Nome>").
JXP.WATER_SIP = 0.02  -- litros por pilula: 1 L = 50 pilulas
JXP.SIP_EPS = 0.0001  -- float: o ultimo gole pode sobrar como 0.0199..., ainda conta
JXP.DRINKS = { Water = true,
               CarbonatedWater = true,
               Cola = true,
               ColaDiet = true, GingerAle = true,
               SpiffoJuice = true }
JXP.DRINK_PREFIXES = { "Soda", "Juice" }

local function isPillDrink(fluidType)
    if not fluidType then return false end
    if JXP.DRINKS[fluidType] then return true end
    return startsWithAny(fluidType, JXP.DRINK_PREFIXES)
end

-- No chao o liquido fica no objeto do mundo, nao no item (como o vanilla le).
function JXP.fluidOf(item)
    if not item or not item.getFluidContainer then return nil end
    local fc = item:getFluidContainer()
    if fc then return fc end
    local world = item.getWorldItem and item:getWorldItem()
    return world and world.getFluidContainer and world:getFluidContainer() or nil
end

function JXP.drinkAmount(item)
    local fc = JXP.fluidOf(item)
    if not fc or fc:isEmpty() then return 0 end
    local fluid = fc:getPrimaryFluid()
    local t = fluid and fluid:getFluidTypeString()
    if not isPillDrink(t) then return 0 end
    return fc:getAmount()
end

local function hasSip(item)
    return JXP.drinkAmount(item) + JXP.SIP_EPS >= JXP.WATER_SIP
end

function JXP.sipsIn(item)
    return math.floor((JXP.drinkAmount(item) + JXP.SIP_EPS) / JXP.WATER_SIP)
end

function JXP.findWater(player)
    return player:getInventory():getFirstEvalRecurse(hasSip)
end

function JXP.waterSips(player)
    local list = player:getInventory():getAllEvalRecurse(hasSip)
    local sips = 0
    for i = 0, list:size() - 1 do
        sips = sips + JXP.sipsIn(list:get(i))
    end
    return sips
end

-- Regras: nil = pode; senao codigo do aviso (+ argumento).
function JXP.checkTrade(player, items)
    if not player or #items == 0 then return "not_found" end
    local list, total = JXP.filterJewels(player, items)
    if #list == 0 then return "worn" end
    local pills = JXP.pillsFor(total)
    if pills == 0 then
        return "not_enough", tostring(JXP.tradeCost() - total)
    end
    local candidates = JXP.candidatePerks(player)
    if #candidates == 0 then return "all_max" end
    return nil
end

function JXP.checkPillItem(player, item)
    if not player or not JXP.isPill(item) then return "not_found" end
    if not JXP.isPillOwner(player, item) then return "not_owner" end
    return nil
end

function JXP.checkPillPlayer(player)
    if #JXP.candidatePerks(player) == 0 then return "all_max" end
    if not JXP.findWater(player) then return "no_water" end
    return nil
end

function JXP.pillXP(perk, level)
    if tonumber(JXP.opt("PillXPMode")) == 1 then
        return tonumber(JXP.opt("PillXPFixed")) or 25
    end
    local pct = (tonumber(JXP.opt("PillXPPercent")) or 10) / 100
    local nextLevelXP = perk:getXpForLevel(level + 1) or 0
    return math.max(1, math.floor(nextLevelXP * pct))
end

return JXP
