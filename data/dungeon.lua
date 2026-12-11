
-- data/dungeon.lua
-- ダンジョンの種類と配置座標を管理する。

local terrainData = require("data.terrain")
local random = require("util.random")

local M = {}

-- ダンジョンの定義
-- ダンジョンIDをキーとして、地形と所属地区を管理する。
M.definitions = {
    -- 北西地区
    northwest_grassland = {
        terrain = terrainData.types.GRASSLAND,
        district = "北西"
    },
    northwest_forest = {
        terrain = terrainData.types.FOREST,
        district = "北西"
    },
    northwest_mountain = {
        terrain = terrainData.types.MOUNTAIN,
        district = "北西"
    },

    -- 北東地区
    northeast_grassland = {
        terrain = terrainData.types.GRASSLAND,
        district = "北東"
    },
    northeast_forest = {
        terrain = terrainData.types.FOREST,
        district = "北東"
    },
    northeast_mountain = {
        terrain = terrainData.types.MOUNTAIN,
        district = "北東"
    },

    -- 南西地区
    southwest_grassland = {
        terrain = terrainData.types.GRASSLAND,
        district = "南西"
    },
    southwest_forest = {
        terrain = terrainData.types.FOREST,
        district = "南西"
    },
    southwest_mountain = {
        terrain = terrainData.types.MOUNTAIN,
        district = "南西"
    },

    -- 南東地区
    southeast_grassland = {
        terrain = terrainData.types.GRASSLAND,
        district = "南東"
    },
    southeast_forest = {
        terrain = terrainData.types.FOREST,
        district = "南東"
    },
    southeast_mountain = {
        terrain = terrainData.types.MOUNTAIN,
        district = "南東"
    }
}

-- ダンジョンの配置座標
-- 初期状態ではラストダンジョンだけを固定配置する。
M.placements = {
    final = {
        x = 42,
        y = 28,
        width = 2,
        height = 2,
        fixed = true
    }
}

-- 地区の所属を取得する。
-- data/world_map.lua と同じ境界を使用する。
local function getDistrict(x, y, options)
    local final = options.finalDungeon

    local splitX
    local splitY

    if final then
        splitX = final.x + math.floor(final.width / 2)
        splitY = final.y + math.floor(final.height / 2)
    else
        splitX = math.floor(options.width / 2)
        splitY = math.floor(options.height / 2)
    end

    local horizontal = x <= splitX and "west" or "east"
    local vertical = y <= splitY and "north" or "south"

    if vertical == "north" and horizontal == "west" then
        return "北西"
    elseif vertical == "north" and horizontal == "east" then
        return "北東"
    elseif vertical == "south" and horizontal == "west" then
        return "南西"
    end

    return "南東"
end

-- 固定場所かどうかを確認する。
local function isFixed(x, y, options)
    if options.isRoad and options.isRoad(x, y) then
        return true
    end

    if options.isBase and options.isBase(x, y) then
        return true
    end

    if options.isFinalDungeon then
        if options.isFinalDungeon(x, y) then
            return true
        end
    elseif options.finalDungeon then
        local final = options.finalDungeon

        if x >= final.x
            and x < final.x + final.width
            and y >= final.y
            and y < final.y + final.height then
            return true
        end
    end

    return false
end

-- ランダムな通常ダンジョン配置を作成する。
--
-- terrainMap:
--   地形マップ terrainMap[y][x]
--
-- options:
--   width          マップ幅
--   height         マップ高さ
--   isRoad         街道判定関数
--   isBase         拠点判定関数
--   isFinalDungeon ラストダンジョン判定関数
--   finalDungeon   ラストダンジョンの配置情報
--
-- 成功:
--   placements
--
-- 失敗:
--   nil, エラー理由
function M.createRandomPlacements(terrainMap, options)
    options = options or {}

    local width = options.width
    local height = options.height

    if type(terrainMap) ~= "table"
        or type(width) ~= "number"
        or type(height) ~= "number" then
        return nil, "invalid_map"
    end

    -- 最初に固定のラストダンジョンを登録する。
    local placements = {
        final = {
            x = M.placements.final.x,
            y = M.placements.final.y,
            width = M.placements.final.width,
            height = M.placements.final.height,
            fixed = true
        }
    }

    if options.finalDungeon then
        placements.final = {
            x = options.finalDungeon.x,
            y = options.finalDungeon.y,
            width = options.finalDungeon.width,
            height = options.finalDungeon.height,
            fixed = true
        }
    end

    -- ダンジョンIDを取得して順番を固定する。
    local ids = {}

    for id in pairs(M.definitions) do
        table.insert(ids, id)
    end

    table.sort(ids)

    -- 既に配置したダンジョンの座標を記録する。
    local occupied = {}

    -- 各ダンジョンを対応する地区・地形から抽選する。
    for _, id in ipairs(ids) do
        local definition = M.definitions[id]
        local candidates = {}

        for y = 1, height do
            for x = 1, width do
                local row = terrainMap[y]
                local terrainType = row and row[x]

                if terrainType == definition.terrain
                    and getDistrict(x, y, options)
                        == definition.district
                    and not isFixed(x, y, options) then

                    local key = tostring(x) .. ":" .. tostring(y)

                    if not occupied[key] then
                        table.insert(candidates, {
                            x = x,
                            y = y
                        })
                    end
                end
            end
        end

        -- 候補がない場合は配置を中断する。
        if #candidates == 0 then
            return nil, "no_location_for_" .. id
        end

        -- 候補をシャッフルして1か所選ぶ。
        local shuffled = random.shuffle(candidates)
        local selected = shuffled[1]

        local key = tostring(selected.x)
            .. ":" .. tostring(selected.y)

        occupied[key] = true

        placements[id] = {
            x = selected.x,
            y = selected.y,
            width = 1,
            height = 1,
            fixed = false
        }
    end

    return placements
end

-- ダンジョンの定義をIDから取得する。
function M.getDefinition(id)
    return M.definitions[id]
end

-- ダンジョンの配置座標をIDから取得する。
function M.getPlacement(id)
    return M.placements[id]
end

return M
