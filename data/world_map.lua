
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


-- ラストダンジョンを中心とした連続した渦巻き順を作成する。
-- 中心から右・下・左・上の順に進む。
local function createSpiralIndexMap(
    width,
    height,
    centerX,
    centerY
)
    local indexMap = {}
    local index = 0
    local count = 0

    local x = centerX
    local y = centerY

    local function addIndex()
        if x >= 1 and x <= width
            and y >= 1 and y <= height then

            local key = tostring(x)
                .. ":"
                .. tostring(y)

            if not indexMap[key] then
                index = index + 1
                indexMap[key] = index
                count = count + 1
            end
        end
    end

    -- 中心タイルを登録する。
    addIndex()

    local directions = {
        {x = 1, y = 0},
        {x = 0, y = 1},
        {x = -1, y = 0},
        {x = 0, y = -1}
    }

    local directionIndex = 1
    local stepLength = 1

    -- マップ内の全タイルに順番を付ける。
    while count < width * height do
        for _ = 1, 2 do
            local direction = directions[directionIndex]

            for _ = 1, stepLength do
                x = x + direction.x
                y = y + direction.y

                addIndex()
            end

            directionIndex = directionIndex + 1

            if directionIndex > #directions then
                directionIndex = 1
            end
        end

        stepLength = stepLength + 1
    end

    return indexMap
end

-- 街道に隣接しているタイルか確認する。
-- 上下左右の4方向を対象にする。
local function isNearRoad(x, y, options)
    if not options.isRoad then
        return false
    end

    local directions = {
        {x = 0, y = -1},
        {x = 0, y = 1},
        {x = -1, y = 0},
        {x = 1, y = 0}
    }

    for _, direction in ipairs(directions) do
        if options.isRoad(
            x + direction.x,
            y + direction.y
        ) then
            return true
        end
    end

    return false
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

    -- ラストダンジョンを渦巻きの中心とする。
    local centerX
    local centerY

    if options.finalDungeon then
        centerX = options.finalDungeon.x
            + math.floor(options.finalDungeon.width / 2)

        centerY = options.finalDungeon.y
            + math.floor(options.finalDungeon.height / 2)
    else
        centerX = math.floor(width / 2)
        centerY = math.floor(height / 2)
    end

    local spiralIndexMap = createSpiralIndexMap(
        width,
        height,
        centerX,
        centerY
    )

    -- 地区ごとに地形を割り当てる。
    for _, tiles in pairs(districts) do
        local totalTiles = #tiles

        local grassCount = math.floor(
            totalTiles * ratio.grassland / totalRatio
        )

        local forestCount = math.floor(
            totalTiles * ratio.forest / totalRatio
        )

        local mountainCount = totalTiles
            - grassCount
            - forestCount

         -- 同じ優先順位のタイルをランダムにする。
        local shuffled = random.shuffle(tiles)
        local randomOrder = {}

        for i, tile in ipairs(shuffled) do
            local key = tostring(tile.x)
                .. ":"
                .. tostring(tile.y)

            randomOrder[key] = i
        end

                -- 各タイルの渦巻き順を取得する。
        for _, tile in ipairs(tiles) do
            local key = tostring(tile.x)
                .. ":"
                .. tostring(tile.y)

            tile.spiralIndex = spiralIndexMap[key] or 0

            tile.nearRoad = isNearRoad(
                tile.x,
                tile.y,
                options
            )

            tile.randomOrder = randomOrder[key] or 0
        end

        -- 草地を配置する。
        -- 街道に隣接するタイルを優先し、
        -- その後は渦巻きの外側から内側へ配置する。
        local grassTiles = {}

        for _, tile in ipairs(tiles) do
            table.insert(grassTiles, tile)
        end

        table.sort(grassTiles, function(a, b)
            if a.nearRoad ~= b.nearRoad then
                return a.nearRoad
            end

            if a.spiralIndex ~= b.spiralIndex then
                return a.spiralIndex > b.spiralIndex
            end

            return a.randomOrder < b.randomOrder
        end)

        local assigned = {}

        for i = 1, grassCount do
            local tile = grassTiles[i]

            if tile then
                terrainMap[tile.y][tile.x] =
                    terrainData.types.GRASSLAND

                assigned[
                    tostring(tile.x) .. ":" .. tostring(tile.y)
                ] = true

                totalCounts.grassland =
                    totalCounts.grassland + 1
            end
        end

        -- 山地を配置する。
        -- ラストダンジョンに近い内側から外側へ配置する。
        local mountainTiles = {}

        for _, tile in ipairs(tiles) do
            local key = tostring(tile.x)
                .. ":"
                .. tostring(tile.y)

            if not assigned[key] then
                table.insert(mountainTiles, tile)
            end
        end

        table.sort(mountainTiles, function(a, b)
            if a.spiralIndex ~= b.spiralIndex then
                return a.spiralIndex < b.spiralIndex
            end

            return a.randomOrder < b.randomOrder
        end)

        for i = 1, mountainCount do
            local tile = mountainTiles[i]

            if tile then
                terrainMap[tile.y][tile.x] =
                    terrainData.types.MOUNTAIN

                assigned[
                    tostring(tile.x) .. ":" .. tostring(tile.y)
                ] = true

                totalCounts.mountain =
                    totalCounts.mountain + 1
            end
        end

        -- 残ったタイルを森林にする。
        for _, tile in ipairs(tiles) do
            local key = tostring(tile.x)
                .. ":"
                .. tostring(tile.y)

            if not assigned[key] then
                terrainMap[tile.y][tile.x] =
                    terrainData.types.FOREST

                totalCounts.forest =
                    totalCounts.forest + 1
            end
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
