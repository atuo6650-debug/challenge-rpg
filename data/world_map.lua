
-- data/world_map.lua
-- 固定の仮ワールドマップデータを作成する。

local terrainData = require("data.terrain")

local M = {}

-- 2点間のマンハッタン距離を取得する。
local function getDistance(x1, y1, x2, y2)
    return math.abs(x1 - x2) + math.abs(y1 - y2)
end

-- ラストダンジョンの範囲までの距離を取得する。
local function getFinalDistance(x, y, final)
    local minDistance = math.huge

    for finalY = final.y, final.y + final.height - 1 do
        for finalX = final.x, final.x + final.width - 1 do
            local distance = getDistance(
                x, y, finalX, finalY
            )

            minDistance = math.min(minDistance, distance)
        end
    end

    return minDistance
end

-- 街道までの距離を取得する。
local function getRoadDistance(x, y, roadTiles)
    local minDistance = math.huge

    for _, road in ipairs(roadTiles) do
        local distance = getDistance(
            x, y, road.x, road.y
        )

        minDistance = math.min(minDistance, distance)
    end

    return minDistance
end

-- 距離が同じ場合は、上の行・左の列を優先する。
local function sortByDistance(a, b, distanceKey)
    if a[distanceKey] ~= b[distanceKey] then
        return a[distanceKey] < b[distanceKey]
    end

    if a.y ~= b.y then
        return a.y < b.y
    end

    return a.x < b.x
end

-- 固定の仮マップを作成する。
-- options:
--   width          マップ幅
--   height         マップ高さ
--   isRoad         街道判定関数
--   isFinalDungeon ラストダンジョン判定関数
--   finalDungeon   ラストダンジョンの配置情報
function M.createFixedMap(options)
    local width = options.width
    local height = options.height
    local isRoad = options.isRoad
    local isFinalDungeon = options.isFinalDungeon
    local final = options.finalDungeon

    local roadTiles = {}
    local candidates = {}

    -- 街道とラストダンジョンを除いた地形候補を集める。
    for y = 1, height do
        for x = 1, width do
            if isRoad(x, y) then
                table.insert(roadTiles, {
                    x = x,
                    y = y
                })

            elseif not isFinalDungeon(x, y) then
                table.insert(candidates, {
                    x = x,
                    y = y,
                    finalDistance = getFinalDistance(
                        x, y, final
                    )
                })
            end
        end
    end

    -- 面積比率から各地形のタイル数を計算する。
    local ratio = terrainData.areaRatio

    local totalRatio = ratio.grassland
        + ratio.forest
        + ratio.mountain

    local totalTiles = #candidates

    local grassCount = math.floor(
        totalTiles * ratio.grassland / totalRatio
    )

    local forestCount = math.floor(
        totalTiles * ratio.forest / totalRatio
    )

    -- 端数がある場合は山地に割り当てる。
    local mountainCount = totalTiles
        - grassCount
        - forestCount

    -- 地形マップを作成する。
    local terrainMap = {}

    for y = 1, height do
        terrainMap[y] = {}
    end

    -- まずラストダンジョンに近い場所から山地にする。
    table.sort(candidates, function(a, b)
        return sortByDistance(a, b, "finalDistance")
    end)

    local remaining = {}

    for i, tile in ipairs(candidates) do
        if i <= mountainCount then
            terrainMap[tile.y][tile.x] =
                terrainData.types.MOUNTAIN
        else
            tile.roadDistance = getRoadDistance(
                tile.x, tile.y, roadTiles
            )

            table.insert(remaining, tile)
        end
    end

    -- 次に街道に近い場所から草地にする。
    table.sort(remaining, function(a, b)
        return sortByDistance(a, b, "roadDistance")
    end)

    for i, tile in ipairs(remaining) do
        if i <= grassCount then
            terrainMap[tile.y][tile.x] =
                terrainData.types.GRASSLAND
        else
            terrainMap[tile.y][tile.x] =
                terrainData.types.FOREST
        end
    end

    return terrainMap, {
        grassland = grassCount,
        forest = forestCount,
        mountain = mountainCount
    }
end

return M
