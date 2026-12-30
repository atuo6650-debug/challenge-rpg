-- field/world.lua
-- ワールドマップの基本データ、座標、地形を管理する。

local M = {}

local terrainData = require("data.terrain")
local dungeonData = require("data.dungeon")
local fieldTerrain = require("field.terrain")
local transition = require("core.transition")
local scene = require("core.scene")
local worldMapData = require("data.world_map")
local save = require("save.save")
local random = require("util.random")
local menu = require("ui.menu")
local state = require("core.state")

-- マップの大きさ
M.TILE_SIZE = 18
M.MAP_WIDTH = 84
M.MAP_HEIGHT = 56

-- 拠点の座標と地区情報
M.bases = {
    {
        id = "base_1",
        name = "拠点1",
        district = "北西",
        x = 15,
        y = 8
    },
    {
        id = "base_2",
        name = "拠点2",
        district = "北東",
        x = 70,
        y = 8
    },
    {
        id = "base_3",
        name = "拠点3",
        district = "南西",
        x = 15,
        y = 49
    },
    {
        id = "base_4",
        name = "拠点4",
        district = "南東",
        x = 70,
        y = 49
    }
}

-- 街道の座標
M.roads = {
    {
        id = "north",
        name = "北側街道",
        points = {{x = 15, y = 8}, {x = 70, y = 8}}
    },
    {
        id = "east",
        name = "東側街道",
        points = {
            {x = 70, y = 8},
            {x = 77, y = 8},
            {x = 77, y = 49},
            {x = 70, y = 49}
        }
    },
    {
        id = "south",
        name = "南側街道",
        points = {{x = 70, y = 49}, {x = 15, y = 49}}
    },
    {
        id = "west",
        name = "西側街道",
        points = {
            {x = 15, y = 49},
            {x = 8, y = 49},
            {x = 8, y = 8},
            {x = 15, y = 8}
        }
    }
}

-- 地形の座標データ
-- terrainMap[y][x] の形式で管理する。
M.terrainMap = {}

-- プレイヤーの移動テスト用の仮初期座標
-- 拠点1の街道上から開始する。
-- 正式な初期配置は別Issueで扱う。
local playerPosition = {
    x = 15,
    y = 8
}

-- プレイヤーの現在座標を取得する
-- 外部から直接座標を書き換えられないよう、コピーを返す。
function M.getPlayerPosition()
    return {
        x = playerPosition.x,
        y = playerPosition.y
    }
end

-- 長押しによる連続移動が可能な状態か取得する。
-- シーン共通のメニュー状態は、呼び出し側で判定する。
function M.canRepeatMovement()
    return playerPosition ~= nil
end

-- 座標がマップ内にあるか確認する
function M.inBounds(x, y)
    return type(x) == "number"
        and type(y) == "number"
        and x >= 1
        and x <= M.MAP_WIDTH
        and y >= 1
        and y <= M.MAP_HEIGHT
        and x == math.floor(x)
        and y == math.floor(y)
end

-- ワールドマップ上のダンジョン入口一覧を取得する。
-- 地形の種類ではなく、配置座標とIDで管理する。
local function getDungeonTargets()
    local targets = {}

    for id, placement in pairs(dungeonData.placements or {}) do
        if type(placement) == "table"
            and type(placement.x) == "number"
            and type(placement.y) == "number" then

            table.insert(targets, {
                id = id,
                x = placement.x,
                y = placement.y,
                width = placement.width or 1,
                height = placement.height or 1
            })
        end
    end

    return targets
end

-- 隣接するダンジョンへの進入を試みる。
-- 成功した場合はシーンを切り替える。
local function enterDungeon(dx, dy)
    local target = transition.findAdjacentTarget(
        playerPosition.x,
        playerPosition.y,
        dx,
        dy,
        getDungeonTargets()
    )

    if not target then
        return false
    end

    local destinationId

    if target.id == "final" then
        destinationId = "final_dungeon"
    else
        destinationId = "dungeon"
    end


-- 退出時に戻るワールドマップ上の座標を保存する。
local returnOptions = {}

if target.id == "final" then
    -- ラストダンジョンの全タイルを退出先候補にする。
    -- 現在の配置は2×2なので、4つの座標が登録される。
    for y = target.y, target.y + target.height - 1 do
        for x = target.x, target.x + target.width - 1 do
            table.insert(returnOptions, {
                sceneId = "world",
                position = {
                    x = x,
                    y = y
                }
            })
        end
    end
else
    -- 通常ダンジョンは、従来どおり入場時の座標に戻る。
    returnOptions = {
        {
            sceneId = "world",
            position = {
                x = playerPosition.x,
                y = playerPosition.y
            }
        }
    }
end


    local success = transition.begin(
        target.id,
        destinationId,
        returnOptions
    )

    if not success then
        return false
    end

    -- 施設に応じたシーンへ切り替える。
    success = scene.change(destinationId, target.id)

    if not success then
        transition.clear()
        return false
    end

    return true
end

-- 隣接する拠点への進入を試みる。
-- 成功した場合はシーンを切り替える。
local function enterBase(dx, dy)
    local target = transition.findAdjacentTarget(
        playerPosition.x,
        playerPosition.y,
        dx,
        dy,
        M.bases
    )

    if not target then
        return false
    end

    -- 進入前のワールドマップ座標を退出先として保存する。
    local returnOptions = {
        {
            sceneId = "world",
            position = {
                x = playerPosition.x,
                y = playerPosition.y
            }
        }
    }

    -- 共通進入・退出システムに登録する。
    local success = transition.begin(
        target.id,
        "town",
        returnOptions
    )

    if not success then
        return false
    end

    -- 地区情報を拠点シーンへ渡す。
    success = scene.change("town", target.district)

    if not success then
        transition.clear()
        return false
    end

    return true
end

-- 拠点をIDから取得する
function M.getBase(id)
    for _, base in ipairs(M.bases) do
        if base.id == id then
            return base
        end
    end

    return nil
end

-- 指定座標が拠点か確認する
function M.isBase(x, y)
    if not M.inBounds(x, y) then
        return false
    end

    for _, base in ipairs(M.bases) do
        if base.x == x and base.y == y then
            return true
        end
    end

    return false
end

-- 指定座標が街道上にあるか確認する
local function isRoad(x, y)
    for _, road in ipairs(M.roads) do
        for i = 1, #road.points - 1 do
            local a = road.points[i]
            local b = road.points[i + 1]

            -- 横方向の街道
            if a.y == b.y and y == a.y then
                if x >= math.min(a.x, b.x)
                    and x <= math.max(a.x, b.x) then
                    return true
                end
            end

            -- 縦方向の街道
            if a.x == b.x and x == a.x then
                if y >= math.min(a.y, b.y)
                    and y <= math.max(a.y, b.y) then
                    return true
                end
            end
        end
    end

    return false
end

-- ラストダンジョンの配置範囲内か確認する
function M.isFinalDungeon(x, y)
    if not M.inBounds(x, y) then
        return false
    end

    local placement = dungeonData.getPlacement("final")

    if not placement or not placement.fixed then
        return false
    end

    return x >= placement.x
        and x < placement.x + placement.width
        and y >= placement.y
        and y < placement.y + placement.height
end


-- 隣接するタイル間の移動が中央の通行不能ラインを横切るか確認する
-- 移動元・移動先の座標を指定する。
function M.isBlockedMove(fromX, fromY, toX, toY)
    if not M.inBounds(fromX, fromY)
        or not M.inBounds(toX, toY) then
        return false
    end

    -- 隣接する上下左右への移動だけを判定する
    local distance = math.abs(toX - fromX)
        + math.abs(toY - fromY)

    if distance ~= 1 then
        return false
    end

    local placement = dungeonData.getPlacement("final")

    if not placement or not placement.fixed then
        return false
    end

    local left = placement.x
    local right = placement.x + placement.width - 1
    local top = placement.y
    local bottom = placement.y + placement.height - 1

    -- 外周街道の座標
    local westRoadX = 8
    local eastRoadX = 77
    local northRoadY = 8
    local southRoadY = 49

    -- 北・南のライン
    -- x方向に隣のタイルへ移動するとき、
    -- 2列の境界を横切る移動を禁止する。
    local verticalLine =
        (
            (fromX == left and toX == right)
            or
            (fromX == right and toX == left)
        )
        and (
            (fromY > northRoadY and fromY < top)
            or
            (fromY > bottom and fromY < southRoadY)
        )

    -- 西・東のライン
    -- y方向に隣のタイルへ移動するとき、
    -- 2行の境界を横切る移動を禁止する。
    local horizontalLine =
        (
            (fromY == top and toY == bottom)
            or
            (fromY == bottom and toY == top)
        )
        and (
            (fromX > westRoadX and fromX < left)
            or
            (fromX > right and fromX < eastRoadX)
        )

    return verticalLine or horizontalLine
end

-- 地形を変更できない固定場所か確認する
function M.isFixedLocation(x, y)
    if not M.inBounds(x, y) then
        return false
    end

    return isRoad(x, y)
        or M.isBase(x, y)
        or M.isFinalDungeon(x, y)
end


-- ワールドマップの地形をランダム生成する。

-- 最後に使用した地形変更方向
local lastTerrainDirection =
    save.loadLastTerrainDirection()

-- 次に使用する地形変更方向を取得する。
-- 初回は east_west、その後は交互に切り替える。
function M.getNextTerrainDirection()
    if lastTerrainDirection == "east_west" then
        return "north_south"
    end

    return "east_west"
end

-- 最後に使用した地形変更方向を保存する。
function M.setLastTerrainDirection(direction)
    local success, message =
        save.saveLastTerrainDirection(direction)

    if not success then
        return false, message
    end

    lastTerrainDirection = direction

    return true
end


-- 街道・拠点・ラストダンジョンは固定する。
M.terrainMap = worldMapData.createFixedMap({
    width = M.MAP_WIDTH,
    height = M.MAP_HEIGHT,

    isRoad = isRoad,
    isBase = M.isBase,
    isFinalDungeon = M.isFinalDungeon,

    finalDungeon = dungeonData.getPlacement("final")
})

-- 地形生成後に通常ダンジョンをランダム配置する。
local placements, placementError =
    dungeonData.createRandomPlacements(
        M.terrainMap,
        {
            width = M.MAP_WIDTH,
            height = M.MAP_HEIGHT,

            isRoad = isRoad,
            isBase = M.isBase,
            isFinalDungeon = M.isFinalDungeon,

            finalDungeon = dungeonData.getPlacement("final")
        }
    )

-- 配置に失敗した場合は理由を表示して停止する。
if not placements then
    error(
        "ワールドマップのダンジョン配置に失敗しました: "
        .. tostring(placementError)
    )
end

-- 生成した配置をダンジョンデータへ反映する。
dungeonData.placements = placements

-- ニューゲーム開始時にワールドマップを初期化する。
-- 地形、通常ダンジョン配置、開始拠点を新しく抽選する。
--
-- 成功: true, 選択した拠点
-- 失敗: false, エラー理由
function M.resetForNewGame()
    -- 新しい地形マップを生成する。
    local newTerrainMap = worldMapData.createFixedMap({
        width = M.MAP_WIDTH,
        height = M.MAP_HEIGHT,

        isRoad = isRoad,
        isBase = M.isBase,
        isFinalDungeon = M.isFinalDungeon,

        finalDungeon = dungeonData.getPlacement("final")
    })

    if type(newTerrainMap) ~= "table"
        or #newTerrainMap == 0 then
        return false, "terrain_generation_failed"
    end

    -- 新しい地形に合わせて通常ダンジョンを配置する。
    local newPlacements, placementError =
        dungeonData.createRandomPlacements(
            newTerrainMap,
            {
                width = M.MAP_WIDTH,
                height = M.MAP_HEIGHT,

                isRoad = isRoad,
                isBase = M.isBase,
                isFinalDungeon = M.isFinalDungeon,

                finalDungeon = dungeonData.getPlacement("final")
            }
        )

    if not newPlacements then
        return false, placementError
    end

    -- 4拠点から均等に1か所を抽選する。
    local selectedBase = random.choice(M.bases)

    if not selectedBase then
        return false, "base_selection_failed"
    end

    -- 地形変更方向の記録を消去する。
    local saveSuccess, saveError =
        save.clearLastTerrainDirection()

    if not saveSuccess then
        return false, saveError
    end

    -- ここから新しいワールドデータを反映する。
    M.terrainMap = newTerrainMap
    dungeonData.placements = newPlacements

    -- 前回の地形変更方向を内部状態からも消去する。
    lastTerrainDirection = nil

    -- 抽選した拠点を開始位置にする。
    playerPosition.x = selectedBase.x
    playerPosition.y = selectedBase.y

    return true, selectedBase
end


-- 地形を変化させ、通常ダンジョンを再配置する。
-- ラストダンジョンのクリア処理から呼び出す予定。
--
-- 成功: true, 変更されたタイル数
-- 失敗: false, エラー理由
function M.changeTerrainAndRepositionDungeons()
    -- 今回使用する方向を取得する。
    local direction = M.getNextTerrainDirection()

    -- 現在の地形を使って、変化後の地形を作成する。
    local changedMap, _, changedCount =
        worldMapData.changeTerrain(
            M.terrainMap,
            {
                width = M.MAP_WIDTH,
                height = M.MAP_HEIGHT,

                direction = direction,
                maxChangedTiles = 100,

                isRoad = isRoad,
                isBase = M.isBase,
                isFinalDungeon = M.isFinalDungeon,

                finalDungeon = dungeonData.getPlacement("final")
            }
        )

    if not changedMap then
        return false, "terrain_change_failed"
    end

    -- 変化後の地形に合わせて通常ダンジョンを再配置する。
    local newPlacements, placementError =
        dungeonData.createRandomPlacements(
            changedMap,
            {
                width = M.MAP_WIDTH,
                height = M.MAP_HEIGHT,

                isRoad = isRoad,
                isBase = M.isBase,
                isFinalDungeon = M.isFinalDungeon,

                finalDungeon = dungeonData.getPlacement("final")
            }
        )

    -- 再配置に失敗した場合は、現在のマップを維持する。
    if not newPlacements then
        return false, placementError
    end

    -- 使用した方向を保存する。
    local saveSuccess, saveError =
        M.setLastTerrainDirection(direction)

    if not saveSuccess then
        return false, saveError
    end

    -- 保存に成功した場合だけ地形と配置を更新する。
    M.terrainMap = changedMap
    dungeonData.placements = newPlacements

    return true, changedCount
end



-- 固定場所の種類を取得する
-- 戻り値: "final_dungeon" / "base" / "road" / nil
function M.getFixedLocationType(x, y)
    if not M.inBounds(x, y) then
        return nil
    end

    if M.isFinalDungeon(x, y) then
        return "final_dungeon"
    end

    if M.isBase(x, y) then
        return "base"
    end

    if isRoad(x, y) then
        return "road"
    end

    return nil
end

-- 座標に地形を設定する
function M.setTerrain(x, y, terrainType)
    if not M.inBounds(x, y) then
        return false
    end

    -- 街道・拠点・ラストダンジョンは固定する
    if M.isFixedLocation(x, y) then
        return false
    end

    -- 街道は固定データから判定するため、ここでは設定できない
    if terrainType == terrainData.types.ROAD then
        return false
    end

    -- 存在する地形か確認する
    if not terrainData.get(terrainType) then
        return false
    end

    M.terrainMap[y] = M.terrainMap[y] or {}
    M.terrainMap[y][x] = terrainType

    return true
end

-- 座標から地形の種類を取得する
function M.getTerrainType(x, y)
    if not M.inBounds(x, y) then
        return nil
    end

    -- ラストダンジョンは通常地形として扱わない
    if M.isFinalDungeon(x, y) then
        return nil
    end

    -- 街道を優先する
    if isRoad(x, y) then
        return terrainData.types.ROAD
    end

    local row = M.terrainMap[y]

    if not row then
        return nil
    end

    return row[x]
end

-- 座標から地形データを取得する
function M.getTerrain(x, y)
    local terrainType = M.getTerrainType(x, y)

    if not terrainType then
        return nil
    end

    return terrainData.get(terrainType)
end

-- 座標から移動時間（秒）を取得する
function M.getMoveSeconds(x, y)
    local terrainType = M.getTerrainType(x, y)

    if not terrainType then
        return nil
    end

    return terrainData.getMoveSeconds(terrainType)
end

-- プレイヤーを上下左右に1タイル移動させる。
-- dx: 左 -1 / 右 1
-- dy: 上 -1 / 下 1
--
-- 成功: true, 消費した秒数
-- 失敗: false, 理由
function M.movePlayer(dx, dy)
    -- 上下左右の1タイル移動だけを許可する。
    if (dx ~= -1 and dx ~= 0 and dx ~= 1)
        or (dy ~= -1 and dy ~= 0 and dy ~= 1) then
        return false, "invalid_direction"
    end

    if math.abs(dx) + math.abs(dy) ~= 1 then
        return false, "invalid_direction"
    end

    local fromX = playerPosition.x
    local fromY = playerPosition.y

    local toX = fromX + dx
    local toY = fromY + dy

    -- マップ外への移動を禁止する。
    if not M.inBounds(toX, toY) then
        return false, "out_of_bounds"
    end

    -- 中央の通行不能ラインを横切る移動を禁止する。
    if M.isBlockedMove(fromX, fromY, toX, toY) then
        return false, "blocked"
    end

    -- 移動先の地形を確認する。
    local terrainType = M.getTerrainType(toX, toY)

    -- 未設定地形やラストダンジョンには移動できない。
    if not terrainType then
        return false, "unassigned_terrain"
    end

    -- 地形に応じて世界時間を進める。
    local success, seconds = fieldTerrain.advanceTime(terrainType)

    if not success then
        return false, "invalid_terrain"
    end

    -- 時間進行が成功した場合だけ座標を更新する。
    playerPosition.x = toX
    playerPosition.y = toY

    return true, seconds
end


-- ワールドマップのシーン機能

-- シーン開始時の処理
-- 退出時に渡された座標があれば、その座標に戻る。
function M.load(position)
    -- シーン開始時に共通メニューを閉じる。
    menu.close()

    if type(position) == "table"
        and M.inBounds(position.x, position.y) then
        playerPosition.x = position.x
        playerPosition.y = position.y
    end
end

-- シーン更新処理
-- ワールドマップは入力による移動で時間が進むため、
-- 現実時間 dt による更新は行わない。
function M.update(dt)
end

-- キー入力によるプレイヤー移動と施設進入
function M.keypressed(key)
    -- メニューが開いている間は、メニュー側で入力と処理を完結させる。
    -- メニュー表示中はワールドマップを移動しない。
    if menu.isOpen() then
        menu.keypressed(key)
        return true
    end

    -- Mキーまたはタッチ操作のMENUボタンで開く。
    if key == "m" then
        menu.toggle("world")
        return true
    end

    local dx = 0
    local dy = 0

    if key == "up" or key == "w" then
        dy = -1
    elseif key == "down" or key == "s" then
        dy = 1
    elseif key == "left" or key == "a" then
        dx = -1
    elseif key == "right" or key == "d" then
        dx = 1
    else
        return false
    end

    -- 先に隣接ダンジョンを確認する。
    if enterDungeon(dx, dy) then
        return true
    end

    -- 次に隣接拠点を確認する。
    if enterBase(dx, dy) then
        return true
    end

    -- 施設がなければ通常のワールドマップ移動を行う。
    return M.movePlayer(dx, dy)
end


-- ワールドマップの描画
-- 描画処理は ui/world_map.lua に任せる。
function M.draw()
    local worldMapUi = require("ui.world_map")

    -- ワールドマップを描画する。
    worldMapUi.draw(0, 0)

    -- 共通メニューを描画する。
    menu.draw(state.worldTime.totalSeconds)
end

return M