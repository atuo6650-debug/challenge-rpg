
-- data/world_map.lua
-- ワールドマップの地形生成と地形変化を管理する。

local terrainData = require("data.terrain")
local random = require("util.random")

local M = {}

-- 地区の所属を取得する。
-- ラストダンジョンの中央位置を基準に4地区へ分ける。
local function getDistrict(x, y, width, height, final)
    local splitX
    local splitY

    if final then
        splitX = final.x + math.floor(final.width / 2)
        splitY = final.y + math.floor(final.height / 2)
    else
        splitX = math.floor(width / 2)
        splitY = math.floor(height / 2)
    end

    local horizontal = x <= splitX and "west" or "east"
    local vertical = y <= splitY and "north" or "south"

    return vertical .. "_" .. horizontal
end

-- 固定場所かどうかを確認する。
local function isFixed(x, y, options)
    if options.isRoad and options.isRoad(x, y) then
        return true
    end

    if options.isBase and options.isBase(x, y) then
        return true
    end

    if options.isFinalDungeon
        and options.isFinalDungeon(x, y) then
        return true
    end

    return false
end

-- 地形マップのコピーを作成する。
local function copyTerrainMap(source, width, height)
    local result = {}

    for y = 1, height do
        result[y] = {}

        for x = 1, width do
            if source[y] then
                result[y][x] = source[y][x]
            end
        end
    end

    return result
end

-- 4地区に分けて地形をランダム配置する。
-- options:
--   width          マップ幅
--   height         マップ高さ
--   isRoad         街道判定関数
--   isBase         拠点判定関数
--   isFinalDungeon ラストダンジョン判定関数
--   finalDungeon   ラストダンジョンの配置情報
--
-- 戻り値:
--   terrainMap, 地形ごとのタイル数
function M.createFixedMap(options)
    options = options or {}

    local width = options.width
    local height = options.height

    if type(width) ~= "number"
        or type(height) ~= "number"
        or width < 1
        or height < 1 then
        return {}, {
            grassland = 0,
            forest = 0,
            mountain = 0
        }
    end

    local terrainMap = {}

    for y = 1, height do
        terrainMap[y] = {}
    end

    -- 4地区それぞれの候補タイルを集める。
  local districts = {
        north_west = {},
        north_east = {},
        south_west = {},
        south_east = {}
    }

    for y = 1, height do
        for x = 1, width do
            if not isFixed(x, y, options) then
                local district = getDistrict(
                    x,
                    y,
                    width,
                    height,
                    options.finalDungeon
                )

                table.insert(districts[district], {
                    x = x,
                    y = y
                })
            end
        end
    end

    local ratio = terrainData.areaRatio

    local totalRatio = ratio.grassland
        + ratio.forest
        + ratio.mountain

    local totalCounts = {
        grassland = 0,
        forest = 0,
        mountain = 0
    }

    -- 地区ごとに候補をシャッフルし、地形を割り当てる。
    for _, tiles in pairs(districts) do
        local shuffled = random.shuffle(tiles)
        local totalTiles = #shuffled

        local grassCount = math.floor(
            totalTiles * ratio.grassland / totalRatio
        )

        local forestCount = math.floor(
            totalTiles * ratio.forest / totalRatio
        )

        local mountainCount = totalTiles
            - grassCount
            - forestCount

        for i, tile in ipairs(shuffled) do
            local terrainType

            if i <= grassCount then
                terrainType = terrainData.types.GRASSLAND
                totalCounts.grassland =
                    totalCounts.grassland + 1

            elseif i <= grassCount + forestCount then
                terrainType = terrainData.types.FOREST
                totalCounts.forest =
                    totalCounts.forest + 1

            else
                terrainType = terrainData.types.MOUNTAIN
                totalCounts.mountain =
                    totalCounts.mountain + 1
            end

            terrainMap[tile.y][tile.x] = terrainType
        end
    end

    return terrainMap, totalCounts
end

-- 地形変化の対象となる組み合わせか確認する。
local function isChangeablePair(typeA, typeB)
    local grass = terrainData.types.GRASSLAND
    local forest = terrainData.types.FOREST
    local mountain = terrainData.types.MOUNTAIN

    return (
        typeA == grass and typeB == forest
    ) or (
        typeA == forest and typeB == grass
    ) or (
        typeA == forest and typeB == mountain
    ) or (
        typeA == mountain and typeB == forest
    )
end

-- 座標を重複判定用のキーに変換する。
local function getTileKey(x, y)
    return tostring(x) .. ":" .. tostring(y)
end

-- 指定方向の地形境界をランダムに変化させる。
-- options:
--   width          マップ幅
--   height         マップ高さ
--   direction      "east_west" または "north_south"
--   maxChangedTiles 最大変化タイル数（初期値100）
--   isRoad         街道判定関数
--   isBase         拠点判定関数
--   isFinalDungeon ラストダンジョン判定関数
--   finalDungeon   ラストダンジョンの配置情報
--
-- 戻り値:
--   変化後の地形マップ
--   次回に使用する方向
--   実際に変化したタイル数
function M.changeTerrain(terrainMap, options)
    options = options or {}

    local width = options.width
    local height = options.height
    local direction = options.direction or "east_west"
    local maxChangedTiles = options.maxChangedTiles or 100

    if type(terrainMap) ~= "table"
        or type(width) ~= "number"
        or type(height) ~= "number" then
        return terrainMap, direction, 0
    end

    if direction ~= "east_west"
        and direction ~= "north_south" then
        return terrainMap, direction, 0
    end

    local changedMap = copyTerrainMap(
        terrainMap,
        width,
        height
    )

    -- 地形境界の隣接ペアを集める。
    local pairsList = {}
    local boundaryTiles = {}

    local function addPair(x1, y1, x2, y2)
        if isFixed(x1, y1, options)
            or isFixed(x2, y2, options) then
            return
        end

        -- 地区をまたぐ変化は行わない。
        local districtA = getDistrict(
            x1, y1, width, height, options.finalDungeon
        )

        local districtB = getDistrict(
            x2, y2, width, height, options.finalDungeon
        )

        if districtA ~= districtB then
            return
        end

        local typeA = changedMap[y1][x1]
        local typeB = changedMap[y2][x2]

        if not isChangeablePair(typeA, typeB) then
            return
        end

        table.insert(pairsList, {
            x1 = x1,
            y1 = y1,
            x2 = x2,
            y2 = y2
        })

        boundaryTiles[getTileKey(x1, y1)] = true
        boundaryTiles[getTileKey(x2, y2)] = true
    end

    -- 東西方向：左右に隣接するタイルを調べる。
    if direction == "east_west" then
        for y = 1, height do
            for x = 1, width - 1 do
                addPair(x, y, x + 1, y)
            end
        end

    -- 南北方向：上下に隣接するタイルを調べる。
    else
        for y = 1, height - 1 do
            for x = 1, width do
                addPair(x, y, x, y + 1)
            end
        end
    end

    -- 境界タイル数の半分を目安にする。
    -- 最大数は100タイル。両側同数にするため偶数にする。
    local boundaryCount = 0

    for _ in pairs(boundaryTiles) do
        boundaryCount = boundaryCount + 1
    end

    local targetTiles = math.floor(boundaryCount / 2)

    targetTiles = math.min(
        targetTiles,
        maxChangedTiles
    )

    targetTiles = math.floor(targetTiles / 2) * 2

    local targetPairs = math.floor(targetTiles / 2)

    -- ペアをランダムな順番にする。
    local shuffledPairs = random.shuffle(pairsList)

    -- 同じタイルを複数回変更しないようにする。
    local usedTiles = {}
    local changedTiles = 0

    for _, pair in ipairs(shuffledPairs) do
        if changedTiles >= targetPairs * 2 then
            break
        end

        local keyA = getTileKey(pair.x1, pair.y1)
        local keyB = getTileKey(pair.x2, pair.y2)

        if not usedTiles[keyA] and not usedTiles[keyB] then
            local typeA = changedMap[pair.y1][pair.x1]
            local typeB = changedMap[pair.y2][pair.x2]

            -- 隣接する2タイルの地形を入れ替える。
            changedMap[pair.y1][pair.x1] = typeB
            changedMap[pair.y2][pair.x2] = typeA

            usedTiles[keyA] = true
            usedTiles[keyB] = true

            changedTiles = changedTiles + 2
        end
    end

    -- 次回は反対方向を使用する。
    local nextDirection

    if direction == "east_west" then
        nextDirection = "north_south"
    else
        nextDirection = "east_west"
    end

    return changedMap, nextDirection, changedTiles
end

return M
