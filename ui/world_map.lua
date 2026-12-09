
-- ui/world_map.lua
-- ワールドマップとミニマップの描画を担当する。

local world = require("field.world")
local terrainData = require("data.terrain")
local dungeonData = require("data.dungeon")

local M = {}

local TILE_SIZE = world.TILE_SIZE

-- 地区の大きさ
local DISTRICT_WIDTH = world.MAP_WIDTH / 2
local DISTRICT_HEIGHT = world.MAP_HEIGHT / 2

-- ミニマップの大きさ
local MINI_SCALE = 1
local MINI_PADDING = 4

-- 地形未設定時の仮表示色
local unknownColor = {0.30, 0.35, 0.30}

-- 通行不能帯の表示色
local blockedColor = {0.12, 0.12, 0.15}

-- 座標が表示地区内にあるか確認する
local function isVisible(x, y, viewport)
    return x >= viewport.startX
        and x <= viewport.endX
        and y >= viewport.startY
        and y <= viewport.endY
end

-- プレイヤーの位置から表示地区を取得する
local function getViewport(position)
    local left = position.x <= DISTRICT_WIDTH
    local upper = position.y <= DISTRICT_HEIGHT

    local startX = left and 1 or DISTRICT_WIDTH + 1
    local startY = upper and 1 or DISTRICT_HEIGHT + 1

    local names = {
        ["1:1"] = "北西地区",
        ["2:1"] = "北東地区",
        ["1:2"] = "南西地区",
        ["2:2"] = "南東地区"
    }

    local column = left and 1 or 2
    local row = upper and 1 or 2

    return {
        startX = startX,
        startY = startY,
        endX = startX + DISTRICT_WIDTH - 1,
        endY = startY + DISTRICT_HEIGHT - 1,
        name = names[column .. ":" .. row]
    }
end

-- 地形色を取得する
local function getTerrainColor(x, y)
    local terrainType = world.getTerrainType(x, y)

    if terrainType then
        local terrain = terrainData.get(terrainType)

        if terrain and terrain.color then
            return terrain.color
        end
    end

    return unknownColor
end

-- 地区内の地形を描画する
local function drawTerrain(originX, originY, viewport)
    for y = viewport.startY, viewport.endY do
        for x = viewport.startX, viewport.endX do
            local color = getTerrainColor(x, y)

            love.graphics.setColor(
                color[1], color[2], color[3], 1
            )

            love.graphics.rectangle(
                "fill",
                originX + (x - viewport.startX) * TILE_SIZE,
                originY + (y - viewport.startY) * TILE_SIZE,
                TILE_SIZE,
                TILE_SIZE
            )
        end
    end
end

-- 拠点を描画する
local function drawBases(originX, originY, viewport)
    for i, base in ipairs(world.bases) do
        if isVisible(base.x, base.y, viewport) then
            local x = originX
                + (base.x - viewport.startX) * TILE_SIZE

            local y = originY
                + (base.y - viewport.startY) * TILE_SIZE

            love.graphics.setColor(0.70, 0.35, 0.85, 1)

            love.graphics.rectangle(
                "fill",
                x + 2,
                y + 2,
                TILE_SIZE - 4,
                TILE_SIZE - 4
            )

            love.graphics.setColor(1, 1, 1, 1)

            love.graphics.printf(
                tostring(i),
                x,
                y + 3,
                TILE_SIZE,
                "center"
            )
        end
    end
end

-- ラストダンジョンを描画する
local function drawFinalDungeon(originX, originY, viewport)
    local placement = dungeonData.getPlacement("final")

    if not placement or not placement.fixed then
        return
    end

    love.graphics.setColor(0.65, 0.15, 0.20, 1)

    for y = placement.y, placement.y + placement.height - 1 do
        for x = placement.x, placement.x + placement.width - 1 do
            if isVisible(x, y, viewport) then
                love.graphics.rectangle(
                    "fill",
                    originX + (x - viewport.startX) * TILE_SIZE,
                    originY + (y - viewport.startY) * TILE_SIZE,
                    TILE_SIZE,
                    TILE_SIZE
                )
            end
        end
    end
end

-- 通常ダンジョンを描画する
local function drawNormalDungeons(originX, originY, viewport)
    for id, placement in pairs(dungeonData.placements or {}) do
        if id ~= "final"
            and type(placement) == "table"
            and type(placement.x) == "number"
            and type(placement.y) == "number" then

            local width = placement.width or 1
            local height = placement.height or 1

            love.graphics.setColor(0.95, 0.75, 0.20, 1)

            for y = placement.y, placement.y + height - 1 do
                for x = placement.x, placement.x + width - 1 do
                    if isVisible(x, y, viewport) then
                        love.graphics.rectangle(
                            "fill",
                            originX + (x - viewport.startX) * TILE_SIZE + 3,
                            originY + (y - viewport.startY) * TILE_SIZE + 3,
                            TILE_SIZE - 6,
                            TILE_SIZE - 6
                        )
                    end
                end
            end
        end
    end
end


-- 十字型通行不能帯を描画する
-- field/world.lua の isBlockedMove() と同じ境界座標を使用する。
-- 現在表示している地区の範囲だけを描画する。
local function drawBlockedAreas(originX, originY, viewport)
    love.graphics.setColor(
        blockedColor[1],
        blockedColor[2],
        blockedColor[3],
        1
    )

    love.graphics.setLineWidth(4)

    -- 縦方向の境界
    -- 北側と南側の通路部分は描画しない。
    local verticalRows = {
        {9, 27},
        {30, 48}
    }

    -- 中央の縦境界が表示地区の左右端にあるか確認する。
    local boundaryX = nil

    if viewport.endX == 42 then
        boundaryX = viewport.endX - viewport.startX + 1
    elseif viewport.startX == 43 then
        boundaryX = 0
    end

    if boundaryX then
        for _, range in ipairs(verticalRows) do
            for y = range[1], range[2] do
                if y >= viewport.startY and y <= viewport.endY then
                    local localY = y - viewport.startY

                    love.graphics.line(
                        originX + boundaryX * TILE_SIZE,
                        originY + localY * TILE_SIZE,
                        originX + boundaryX * TILE_SIZE,
                        originY + (localY + 1) * TILE_SIZE
                    )
                end
            end
        end
    end

    -- 横方向の境界
    -- 西側と東側の通路部分は描画しない。
    local horizontalRanges = {
        {9, 41},
        {44, 76}
    }

    -- 中央の横境界が表示地区の上下端にあるか確認する。
    local boundaryY = nil

    if viewport.endY == 28 then
        boundaryY = viewport.endY - viewport.startY + 1
    elseif viewport.startY == 29 then
        boundaryY = 0
    end

    if boundaryY then
        for _, range in ipairs(horizontalRanges) do
            for x = range[1], range[2] do
                if x >= viewport.startX and x <= viewport.endX then
                    local localX = x - viewport.startX

                    love.graphics.line(
                        originX + localX * TILE_SIZE,
                        originY + boundaryY * TILE_SIZE,
                        originX + (localX + 1) * TILE_SIZE,
                        originY + boundaryY * TILE_SIZE
                    )
                end
            end
        end
    end

    love.graphics.setLineWidth(1)
end


-- プレイヤーを描画する
local function drawPlayer(originX, originY, position, viewport)
    if not isVisible(position.x, position.y, viewport) then
        return
    end

    love.graphics.setColor(0.15, 0.45, 0.95, 1)

    love.graphics.rectangle(
        "fill",
        originX + (position.x - viewport.startX) * TILE_SIZE,
        originY + (position.y - viewport.startY) * TILE_SIZE,
        TILE_SIZE - 1,
        TILE_SIZE - 1
    )
end

-- 拠点とラストダンジョンの距離を比較する
local function isNearFinalDungeon(position)
    local baseDistance = math.huge

    for _, base in ipairs(world.bases) do
        local distance = math.abs(position.x - base.x)
            + math.abs(position.y - base.y)

        baseDistance = math.min(baseDistance, distance)
    end

    local final = dungeonData.getPlacement("final")

    if not final then
        return false
    end

    local finalX = final.x + (final.width - 1) / 2
    local finalY = final.y + (final.height - 1) / 2

    local finalDistance = math.abs(position.x - finalX)
        + math.abs(position.y - finalY)

    return finalDistance < baseDistance
end

-- ミニマップを描画する
local function drawMiniMap(position)
    local mapWidth = world.MAP_WIDTH * MINI_SCALE
    local mapHeight = world.MAP_HEIGHT * MINI_SCALE

    local panelWidth = mapWidth + MINI_PADDING * 2
    local panelHeight = mapHeight + MINI_PADDING * 2

    local screenWidth, screenHeight = love.graphics.getDimensions()

    -- 拠点に近い場合は左側、
    -- ラストダンジョンに近い場合は右側に配置する。
    local nearFinal = isNearFinalDungeon(position)

    local panelX = nearFinal
        and math.max(0, screenWidth - panelWidth - 10)
        or 10

    local panelY = math.max(0, screenHeight - panelHeight - 10)

    local mapX = panelX + MINI_PADDING
    local mapY = panelY + MINI_PADDING

    -- 背景
    love.graphics.setColor(0.05, 0.05, 0.05, 0.90)

    love.graphics.rectangle(
        "fill",
        panelX,
        panelY,
        panelWidth,
        panelHeight
    )

    -- 全体の地形
    for y = 1, world.MAP_HEIGHT do
        for x = 1, world.MAP_WIDTH do
            local color = getTerrainColor(x, y)

            love.graphics.setColor(
                color[1], color[2], color[3], 1
            )

            love.graphics.rectangle(
                "fill",
                mapX + (x - 1) * MINI_SCALE,
                mapY + (y - 1) * MINI_SCALE,
                MINI_SCALE,
                MINI_SCALE
            )
        end
    end

    -- 地区の境界
    love.graphics.setColor(1, 1, 1, 0.8)

    love.graphics.line(
        mapX + DISTRICT_WIDTH * MINI_SCALE,
        mapY,
        mapX + DISTRICT_WIDTH * MINI_SCALE,
        mapY + mapHeight
    )

    love.graphics.line(
        mapX,
        mapY + DISTRICT_HEIGHT * MINI_SCALE,
        mapX + mapWidth,
        mapY + DISTRICT_HEIGHT * MINI_SCALE
    )

    -- 拠点
    love.graphics.setColor(0.85, 0.35, 1, 1)

    for _, base in ipairs(world.bases) do
        love.graphics.rectangle(
            "fill",
            mapX + (base.x - 1) * MINI_SCALE,
            mapY + (base.y - 1) * MINI_SCALE,
            2,
            2
        )
    end

    -- ラストダンジョン
    local final = dungeonData.getPlacement("final")

    if final then
        love.graphics.setColor(1, 0.15, 0.15, 1)

        love.graphics.rectangle(
            "fill",
            mapX + (final.x - 1) * MINI_SCALE,
            mapY + (final.y - 1) * MINI_SCALE,
            final.width * MINI_SCALE,
            final.height * MINI_SCALE
        )
    end

    -- 通常ダンジョン
    love.graphics.setColor(1, 0.80, 0.15, 1)

    for id, placement in pairs(dungeonData.placements or {}) do
        if id ~= "final"
            and type(placement) == "table"
            and type(placement.x) == "number"
            and type(placement.y) == "number" then

            love.graphics.rectangle(
                "fill",
                mapX + (placement.x - 1) * MINI_SCALE,
                mapY + (placement.y - 1) * MINI_SCALE,
                2,
                2
            )
        end
    end

    -- プレイヤー位置
    love.graphics.setColor(0.15, 0.45, 1, 1)

    love.graphics.rectangle(
        "fill",
        mapX + (position.x - 1) * MINI_SCALE - 1,
        mapY + (position.y - 1) * MINI_SCALE - 1,
        3,
        3
    )

    -- 枠線
    love.graphics.setColor(1, 1, 1, 1)

    love.graphics.rectangle(
        "line",
        panelX,
        panelY,
        panelWidth,
        panelHeight
    )
end

-- ワールドマップ全体の描画
function M.draw(originX, originY)
    originX = originX or 0
    originY = originY or 0

    local position = world.getPlayerPosition()
    local viewport = getViewport(position)

    -- 現在の地区だけを描画する
    drawTerrain(originX, originY, viewport)

    drawBases(originX, originY, viewport)
    drawFinalDungeon(originX, originY, viewport)
    drawNormalDungeons(originX, originY, viewport)
    drawBlockedAreas(originX, originY, viewport)
    drawPlayer(originX, originY, position, viewport)

    -- 地区の枠線
    love.graphics.setColor(1, 1, 1, 0.8)

    love.graphics.rectangle(
        "line",
        originX,
        originY,
        DISTRICT_WIDTH * TILE_SIZE,
        DISTRICT_HEIGHT * TILE_SIZE
    )

    -- 地区名
    love.graphics.setColor(1, 1, 1, 1)

    love.graphics.print(
        viewport.name,
        originX,
        originY + DISTRICT_HEIGHT * TILE_SIZE + 4
    )

    -- 全体ミニマップ
    drawMiniMap(position)

    love.graphics.setColor(1, 1, 1, 1)
end

return M
