
-- data/dungeon.lua
-- ダンジョンの種類と配置座標を管理する。

local terrainData = require("data.terrain")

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
-- ダンジョンIDをキーとして、ワールドマップ上の座標を管理する。
M.placements = {
    -- ラストダンジョン
    -- 84×56マップの中央に2×2タイルで固定する。
    final = {
        x = 42,
        y = 28,
        width = 2,
        height = 2,
        fixed = true
    }
}

-- ダンジョンの定義をIDから取得する
function M.getDefinition(id)
    return M.definitions[id]
end

-- ダンジョンの配置座標をIDから取得する
function M.getPlacement(id)
    return M.placements[id]
end

return M
