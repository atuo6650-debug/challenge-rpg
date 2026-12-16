
-- ui/touch_controls.lua
-- タッチボタンの表示とタッチ位置の判定を担当する。
-- ゲームロジックやシーンの切り替え処理は行わない。

local M = {}

-- ボタンの大きさ
local BUTTON_RADIUS_MIN = 28
local BUTTON_RADIUS_MAX = 44

-- 画面端からの余白
local BUTTON_MARGIN = 12

-- ボタンの配置と既存キーの対応
local function getButtons()
    local width, height = love.graphics.getDimensions()

    local radius = math.min(width, height) * 0.10
    radius = math.max(BUTTON_RADIUS_MIN, radius)
    radius = math.min(BUTTON_RADIUS_MAX, radius)

    local margin = radius + BUTTON_MARGIN

    return {
        {
            label = "BACK",
            key = "escape",
            x = margin,
            y = margin
        },
        {
            label = "UP",
            key = "up",
            x = width - margin,
            y = margin
        },
        {
            label = "LEFT",
            key = "left",
            x = margin,
            y = height / 2
        },
        {
            label = "RIGHT",
            key = "right",
            x = width - margin,
            y = height / 2
        },
        {
            label = "DOWN",
            key = "down",
            x = margin,
            y = height - margin
        },
        {
            label = "OK",
            key = "return",
            x = width - margin,
            y = height - margin
        },
        {
            label = "MENU",
            key = "m",
            x = width / 2,
            y = height - margin
        }
    }, radius
end


-- タッチ位置から対応するキー名を取得する。
-- x, y はLÖVEのタッチ入力と同じピクセル座標。
function M.getKeyAt(x, y)
    if type(x) ~= "number" or type(y) ~= "number" then
        return nil
    end

    local buttons, radius = getButtons()

    for _, button in ipairs(buttons) do
        local dx = x - button.x
        local dy = y - button.y

        if dx * dx + dy * dy <= radius * radius then
            return button.key
        end
    end

    return nil
end


    local width, height = love.graphics.getDimensions()
    local buttons, radius = getButtons()

    -- 正規化座標を画面座標に変換
    local touchX = x * width
    local touchY = y * height

    for _, button in ipairs(buttons) do
        local dx = touchX - button.x
        local dy = touchY - button.y

        if dx * dx + dy * dy <= radius * radius then
            return button.key
        end
    end

    return nil
end

-- タッチボタンを描画する。
function M.draw()
    local buttons, radius = getButtons()

    local font = love.graphics.getFont()
    local fontHeight = font:getHeight()

    for _, button in ipairs(buttons) do
        -- ボタン背景
        love.graphics.setColor(0.1, 0.1, 0.1, 0.65)

        love.graphics.circle(
            "fill",
            button.x,
            button.y,
            radius
        )

        -- ボタン枠
        love.graphics.setColor(1, 1, 1, 0.85)

        love.graphics.setLineWidth(2)

        love.graphics.circle(
            "line",
            button.x,
            button.y,
            radius
        )

        -- ボタン文字
        love.graphics.setColor(1, 1, 1, 1)

        love.graphics.printf(
            button.label,
            button.x - radius,
            button.y - fontHeight / 2,
            radius * 2,
            "center"
        )
    end

    -- 描画色を初期状態に戻す
    love.graphics.setColor(1, 1, 1, 1)
end

return M
