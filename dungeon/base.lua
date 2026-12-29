
local battle = require("battle.battle")
local status = require("battle.status")
local enemies = require("data.enemy")
local fieldUi = require("ui.field_ui")
local menu = require("ui.menu")
local town = require("town.town")
local state = require("core.state")
local time = require("core.time")
local inputNotice = require("ui.input_notice")
local transition = require("core.transition")
local scene = require("core.scene")
local dungeonData = require("data.dungeon")

local M = {}

local TILE_SIZE = 18
local mapWidth = 42
local mapHeight = 28
local sightRange = 6
local encounterDistance = 1

local map = {}
local rooms = {}
local player = nil
local dungeonEnemies = {}
local mode = "dungeon"
local currentDistrict = nil
local stairsPosition = nil
local currentFloor = 1
local currentDungeonId = nil


-- ダンジョンIDから所属地区を取得する。
local function getDungeonDistrict(targetId)
    local definition = dungeonData.getDefinition(targetId)

    if not definition then
        return nil
    end

    local district = definition.district

    if district == "北西"
        or district == "北東"
        or district == "南西"
        or district == "南東" then
        return district
    end

    return nil
end


-- 戦闘中の共通tick管理
local tickAccumulator = 0
local enemyMoveTickCount = 0
local activeBattleEnemy = nil
local pendingBattleEnemy = nil

local aiTypes = {
    SEE_PLAYER = "see_player",
    NEAR_PLAYER = "near_player",
    PACK_HUNTER = "pack_hunter",
    PATROL_INNER = "patrol_inner"
}

local function createWalls()
    map = {}
    rooms = {}
    for y = 1, mapHeight do
        map[y] = {}
        for x = 1, mapWidth do
            map[y][x] = 1
        end
    end
end

local function inBounds(x, y)
    return x >= 1 and x <= mapWidth and y >= 1 and y <= mapHeight
end

local function isFloor(x, y)
    return inBounds(x, y) and map[y][x] == 0
end

local function createRoom(x, y, w, h)
    for yy = y, math.min(y + h, mapHeight - 1) do
        for xx = x, math.min(x + w, mapWidth - 1) do
            map[yy][xx] = 0
        end
    end
end

local function generateRooms()
    for _ = 1, 8 do
        local w = math.random(4, 8)
        local h = math.random(4, 8)
        local x = math.random(2, mapWidth - w - 1)
        local y = math.random(2, mapHeight - h - 1)
        createRoom(x, y, w, h)
        table.insert(rooms, {x = x, y = y, w = w, h = h})
    end
end

local function createCorridor(x1, y1, x2, y2)
    for x = math.min(x1, x2), math.max(x1, x2) do
        map[y1][x] = 0
    end
    for y = math.min(y1, y2), math.max(y1, y2) do
        map[y][x2] = 0
    end
end

local function connectRooms()
    for i = 2, #rooms do
        local r1 = rooms[i - 1]
        local r2 = rooms[i]
        local x1 = r1.x + math.floor(r1.w / 2)
        local y1 = r1.y + math.floor(r1.h / 2)
        local x2 = r2.x + math.floor(r2.w / 2)
        local y2 = r2.y + math.floor(r2.h / 2)
        createCorridor(x1, y1, x2, y2)
    end
end

local function generateMap()
    createWalls()
    generateRooms()
    connectRooms()
end

local function centerOf(room)
    return room.x + math.floor(room.w / 2), room.y + math.floor(room.h / 2)
end

local function distance(a, b)
    return math.abs(a.x - b.x) + math.abs(a.y - b.y)
end

local function canSee(a, b, range)
    if distance(a, b) > range then return false end
    if a.x == b.x then
        for y = math.min(a.y, b.y) + 1, math.max(a.y, b.y) - 1 do
            if map[y][a.x] == 1 then return false end
        end
        return true
    end
    if a.y == b.y then
        for x = math.min(a.x, b.x) + 1, math.max(a.x, b.x) - 1 do
            if map[a.y][x] == 1 then return false end
        end
        return true
    end
    return distance(a, b) <= range
end

local function occupied(x, y, except)
    if player and player ~= except and player.x == x and player.y == y then return true end
    for _, e in ipairs(dungeonEnemies) do
        if e ~= except and e.alive and e.x == x and e.y == y then return true end
    end
    return false
end

local function tryMove(actor, dx, dy)
    local nx, ny = actor.x + dx, actor.y + dy
    if not isFloor(nx, ny) or occupied(nx, ny, actor) then return false end
    if actor ~= player and stairsPosition and stairsPosition.x == nx and stairsPosition.y == ny then return false end
    actor.x, actor.y = nx, ny
    return true
end

local function stepToward(actor, target)
    local choices = {}
    if target.x > actor.x then table.insert(choices, {1, 0}) end
    if target.x < actor.x then table.insert(choices, {-1, 0}) end
    if target.y > actor.y then table.insert(choices, {0, 1}) end
    if target.y < actor.y then table.insert(choices, {0, -1}) end
    for _, d in ipairs(choices) do
        if tryMove(actor, d[1], d[2]) then return true end
    end
    return false
end

local function patrolInner(actor)
    local dirs = {{1, 0}, {0, 1}, {-1, 0}, {0, -1}}
    for i = 0, 3 do
        local d = dirs[((actor.patrolDir + i - 1) % 4) + 1]
        local nx, ny = actor.x + d[1], actor.y + d[2]
        local nearWall = not isFloor(nx + d[1] * 2, ny + d[2] * 2)
        if isFloor(nx, ny) and not occupied(nx, ny, actor) and not nearWall then
            actor.x, actor.y = nx, ny
            actor.patrolDir = ((actor.patrolDir + i - 1) % 4) + 1
            return
        end
    end
    actor.patrolDir = (actor.patrolDir % 4) + 1
end

local function seesOtherEnemy(actor)
    for _, other in ipairs(dungeonEnemies) do
        if other ~= actor and other.alive and canSee(actor, other, sightRange) then
            return true
        end
    end
    return false
end

local function updateEnemy(actor)
    if actor.aiType == aiTypes.SEE_PLAYER and canSee(actor, player, sightRange) then
        stepToward(actor, player)
    elseif actor.aiType == aiTypes.NEAR_PLAYER and distance(actor, player) <= 3 then
        stepToward(actor, player)
    elseif actor.aiType == aiTypes.PACK_HUNTER and ((canSee(actor, player, sightRange) and seesOtherEnemy(actor)) or distance(actor, player) <= 3) then
        stepToward(actor, player)
    elseif actor.aiType == aiTypes.PATROL_INNER then
        patrolInner(actor)
    end
end

local function startBattle(enemyActor)
    if mode ~= "dungeon" or not enemyActor or not enemyActor.alive then
        return
    end

    mode = "battle"
    activeBattleEnemy = enemyActor
    tickAccumulator = 0

    battle.start(player.unit, enemyActor.unit, function(result)
        if result == "You Win" then
            enemyActor.alive = false
            mode = "dungeon"
        elseif result == "You Lose" then
            mode = "town"
            scene.change("town", currentDistrict, player.unit, "defeat")
        end

        activeBattleEnemy = nil
        tickAccumulator = 0
    end)
end

local function placeStairs()
    local room = rooms[#rooms] or rooms[1]
    if not room then
        stairsPosition = nil
        return
    end

    local sx, sy = centerOf(room)
    stairsPosition = {x = sx, y = sy}
end

local function createDungeonEnemies()
    dungeonEnemies = {}
    local enemyAi = {aiTypes.SEE_PLAYER, aiTypes.NEAR_PLAYER, aiTypes.PACK_HUNTER, aiTypes.PATROL_INNER}
    for i = 1, 2 do
        local room = rooms[#rooms - i + 1] or rooms[1]
        local ex, ey = centerOf(room)
        if stairsPosition and ex == stairsPosition.x and ey == stairsPosition.y then
            local fallback = rooms[math.max(1, #rooms - i)] or rooms[1]
            ex, ey = centerOf(fallback)
        end
        local unit = battle.createUnit(enemies.enemy)
        unit.name = unit.name .. currentFloor .. "-" .. i
        table.insert(dungeonEnemies, {x = ex, y = ey, unit = unit, alive = true, aiType = enemyAi[math.random(#enemyAi)], patrolDir = i})
    end
end

local function descendStairs()
    currentFloor = currentFloor + 1
    generateMap()
    local px, py = centerOf(rooms[1])
    player.x, player.y = px, py
    player.district = currentDistrict
    placeStairs()
    createDungeonEnemies()
    menu.close()
end

local function checkStairs()
    if stairsPosition and player.x == stairsPosition.x and player.y == stairsPosition.y then
        descendStairs()
        return true
    end
    return false
end

local function checkEncounter()
    if mode ~= "dungeon" then return false end

    for _, e in ipairs(dungeonEnemies) do
        if e.alive and distance(player, e) <= encounterDistance then
            -- 戦闘開始要求を保持し、更新ループで一度だけ開始する。
            pendingBattleEnemy = e
            return true
        end
    end
    return false
end

-- ワールドマップへ戻る。
-- transitionに保存された退出先情報を利用する。
local function returnToWorldMap()
    local success, exitOption = transition.takeExit()

    if not success then
        return false
    end

    -- 退出先シーンへ切り替える。
    -- positionはワールドマップへ渡される。
    success = scene.change(
        exitOption.sceneId,
        exitOption.position
    )

    -- シーン切り替えが成功した場合だけ進入情報を解除する。
    if success then
        transition.clear()
        return true
    end

    return false
end

-- 共通メニューから呼び出す、町への帰還処理。
function M.returnToTown()
    if not player or not player.unit or not currentDistrict then
        return false
    end

    return scene.change(
        "town",
        currentDistrict,
        player.unit
    )
end

-- 共通メニューから呼び出す、ワールドマップへの帰還処理。
function M.returnToWorldMap()
    return returnToWorldMap()
end

function M.load(targetId)
    -- シーン読み込み時に共通メニューを閉じる。
    menu.close()

    currentDungeonId = targetId
    currentDistrict = getDungeonDistrict(targetId)

    assert(
        currentDistrict,
        "ダンジョンの所属地区が設定されていません: "
            .. tostring(targetId)
    )

    math.randomseed(os.time())
    currentFloor = 1
    tickAccumulator = 0
    enemyMoveTickCount = 0
    activeBattleEnemy = nil
    pendingBattleEnemy = nil
    generateMap()
    local px, py = centerOf(rooms[1])
        
    local playerUnit = state.getPlayerUnit()

    assert(
        playerUnit,
        "共有プレイヤーが初期化されていません"
    )

    player = {
        x = px,
        y = py,
        district = currentDistrict,
        unit = playerUnit
    }
    
    status.clearStatusGauges(player.unit)
    placeStairs()
    createDungeonEnemies()

    mode = "dungeon"
end

-- 味方のHPを確認し、必要なら戦闘速度を最低速度に変更する。
local function checkHpAutoSlowdown()
    local speedLevel = state.getBattleSetting("battleSpeedLevel")

    -- すでに最低速度なら変更しない。
    if speedLevel <= 1 then
        return
    end

    local threshold = state.getBattleSetting(
        "hpAutoSlowdownThreshold"
    )

    local allies = battle.getAllies()

    -- 味方のうち1人でも基準以下なら最低速度に変更する。
    for _, ally in ipairs(allies) do
        if ally.maxhp
            and ally.maxhp > 0
            and ally.hp <= ally.maxhp * threshold / 100
        then
            state.setBattleSetting("battleSpeedLevel", 1)

            inputNotice.showMessage(
                "HP低下により戦闘速度を最低速度に変更しました"
            )

            return
        end
    end
end

-- 共通tickを1回進め、戦闘と世界時間を同期させる。
-- 1 tick = time.SECONDS_PER_TICK 秒。世界時間はここで一度だけ加算する。
local function updateBattleTick()
    battle.updateTick()

    -- 戦闘が継続している場合だけHPを確認する。
    if mode == "battle" then
        checkHpAutoSlowdown()
    end

    state.advanceWorldTime(time.ticksToSeconds(1))

    -- 戦闘中もダンジョン内の敵シンボルは36共通tickごとに1歩進む。
    enemyMoveTickCount = enemyMoveTickCount + 1
    if enemyMoveTickCount >= 36 then
        enemyMoveTickCount = enemyMoveTickCount - 36
        for _, e in ipairs(dungeonEnemies) do
            if e.alive and e ~= activeBattleEnemy then
                updateEnemy(e)
            end
        end
    end
end

-- 長押しによる連続移動が可能な状態か取得する。
-- シーン共通のメニュー状態は、呼び出し側で判定する。
function M.canRepeatMovement()
    return mode == "dungeon"
        and player ~= nil
        and pendingBattleEnemy == nil
end

function M.update(dt)
    if mode == "town" then return end

    if mode == "battle" then
        -- 選択中の戦闘速度に応じて、現実時間のtick間隔を決める。
        tickAccumulator = tickAccumulator + dt

        local tickInterval = time.getRealSecondsPerTick(
            state.getBattleSetting("battleSpeedLevel")
        )

        while tickAccumulator >= tickInterval and mode == "battle" do
            tickAccumulator = tickAccumulator - tickInterval

            updateBattleTick()

            -- HP自動減速が発生した場合も、次のtickから新しい間隔を使う。
            tickInterval = time.getRealSecondsPerTick(
                state.getBattleSetting("battleSpeedLevel")
            )
        end

        return
    end

    if pendingBattleEnemy then
        local enemyActor = pendingBattleEnemy
        pendingBattleEnemy = nil
        if enemyActor.alive then
            startBattle(enemyActor)
            return
        end
    end

    checkEncounter()
end

function M.keypressed(key)
    if mode == "town" then
        return
    end

    if mode ~= "dungeon" then
        return
    end

    -- メニューが開いている間は、メニュー側で入力を処理する。
    if menu.isOpen() then
        menu.keypressed(key)

        -- 選択結果をIDで受け取り、ダンジョン側で実行する。
        local selectedId = menu.takeSelection()

        if selectedId == "return_town" then
            scene.change("town", currentDistrict, player.unit)
            return
        end

        if selectedId == "return_world" then
            returnToWorldMap()
            return
        end

        return
    end

    -- Mキーまたはタッチ操作のMENUボタンでメニューを開く。
    if key == "m" then
        menu.toggle("dungeon")
        return
    end

    -- 通常のダンジョン移動。
    local moved = false

    if key == "up" or key == "w" then
        moved = tryMove(player, 0, -1)
    end

    if key == "down" or key == "s" then
        moved = tryMove(player, 0, 1)
    end

    if key == "left" or key == "a" then
        moved = tryMove(player, -1, 0)
    end

    if key == "right" or key == "d" then
        moved = tryMove(player, 1, 0)
    end

    if moved then
        state.advanceWorldTime(360)

        if not checkStairs() and not checkEncounter() then
            for _, e in ipairs(dungeonEnemies) do
                if e.alive then
                    updateEnemy(e)
                end
            end

            checkEncounter()
        end
    end
end

local function drawTile(x, y, color)
    love.graphics.setColor(color)
    love.graphics.rectangle("fill", (x - 1) * TILE_SIZE, (y - 1) * TILE_SIZE, TILE_SIZE - 1, TILE_SIZE - 1)
end

function M.draw()
    if mode == "town" then
        town.draw()
        return
    end
    if mode == "battle" then
        battle.draw()
        return
    end

    for y = 1, mapHeight do
        for x = 1, mapWidth do
            if map[y][x] == 1 then
                drawTile(x, y, {0.15, 0.15, 0.18})
            else
                drawTile(x, y, {0.35, 0.35, 0.38})
            end
        end
    end

    if stairsPosition then drawTile(stairsPosition.x, stairsPosition.y, {0.1, 0.75, 0.25}) end
    for _, e in ipairs(dungeonEnemies) do
        if e.alive then drawTile(e.x, e.y, {0.8, 0.15, 0.15}) end
    end
    drawTile(player.x, player.y, {0.15, 0.45, 0.95})
    love.graphics.setColor(1, 1, 1)
    love.graphics.print("Dungeon F" .. currentFloor .. ": arrow/WASD move, green stairs descends", 10, mapHeight * TILE_SIZE + 8)
    love.graphics.print("Sight range: " .. sightRange .. " tiles", 10, mapHeight * TILE_SIZE + 24)
        -- HUD表示
    fieldUi.draw(player.unit, state.worldTime.totalSeconds)

    -- 共通メニュー表示
    menu.draw(state.worldTime.totalSeconds)
end

M.aiTypes = aiTypes
M.generateMap = generateMap

return M
