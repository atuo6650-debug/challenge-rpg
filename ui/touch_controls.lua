
-- ui/touch_controls.lua
-- タッチボタンの表示、タッチ位置の判定、
-- ダブルタップの検出を担当する。
-- ゲームロジックやシーンの切り替え処理は行わない。

local M = {}

-- ボタンの大きさ
local BUTTON_RADIUS_MIN = 28
local BUTTON_RADIUS_MAX = 44

-- 画面端からの余白
local BUTTON_MARGIN = 12

-- ダブルタップの判定設定
-- 2回のタッチの間隔がこの秒数以内なら候補とする。
M.DOUBLE_TAP_INTERVAL = 0.30

-- 2回のタッチ位置の許容距離（ピクセル）
M.DOUBLE_TAP_DISTANCE = 64

-- 1回目のタッチ情報
local lastTap = nil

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

-- ダブルタップの記録をリセットする。
function M.resetDoubleTap()
    lastTap = nil
end

-- 状態クリア。
-- シーン切り替え時などに呼び出す。
function M.clearStates()
    M.resetDoubleTap()
end

-- タッチ位置がダブルタップか判定する。
-- ボタン範囲外のタッチに対して呼び出す。
-- 戻り値: ダブルタップなら true、それ以外は false。
function M.isDoubleTapAt(x, y, currentTime)
    if type(x) ~= "number" or type(y) ~= "number" then
        lastTap = nil
        return false
    end

    -- 時刻を省略した場合は現在時刻を使用する。
    currentTime = currentTime or love.timer.getTime()

    if type(currentTime) ~= "number" then
        lastTap = nil
        return false
    end

    if lastTap then
        local elapsed = currentTime - lastTap.time

        local dx = x - lastTap.x
        local dy = y - lastTap.y

        local distanceSquared = dx * dx + dy * dy
        local maxDistance = M.DOUBLE_TAP_DISTANCE

        -- 時間と距離の両方が条件内ならダブルタップ。
        if elapsed >= 0
            and elapsed <= M.DOUBLE_TAP_INTERVAL
            and distanceSquared <= maxDistance * maxDistance then

            -- 連続して誤判定しないよう記録を消す。
            lastTap = nil
            return true
        end
    end

    -- 今回のタッチを次の1回目として記録する。
    lastTap = {
        x = x,
        y = y,
        time = currentTime
    }

    return false
end

-- タッチボタンを描画する。
-- showButtonsがfalseでもMENUは表示する。
-- 非表示にしてもタッチ判定は無効にしない。
function M.draw(showButtons)
    local buttons, radius = getButtons()

    local font = love.graphics.getFont()
    local fontHeight = font:getHeight()

    for _, button in ipairs(buttons) do
        -- MENUは常に表示する。
        -- その他のボタンは表示設定に従う。
        if button.key == "m" or showButtons == true then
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
    end

    -- 描画色を初期状態に戻す。
    love.graphics.setColor(1, 1, 1, 1)
end

return M
