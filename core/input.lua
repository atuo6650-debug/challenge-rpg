-- core/input.lua
-- キーボードとタッチ操作の共通入力管理。
-- 入力方式の優先制御と押下・解放状態を管理する。
-- ゲーム内の操作内容は各シーンに任せる。

local M = {}

-- 現在の優先入力方式
-- "keyboard" / "touch" / nil
local inputMode = nil

-- キーボードの押下状態
local pressedKeys = {}

-- シーン切り替え時に解放待ちとなるキー
local blockedKeys = {}

-- タッチIDの押下状態
local pressedTouches = {}

-- シーン切り替え時に解放待ちとなるタッチID
local blockedTouches = {}

-- タッチIDと仮想キーの対応
local touchKeys = {}

-- 同じ仮想キーを押しているタッチ数
local touchKeyCounts = {}

-- 方向入力の長押し設定（現実時間の秒数）
local REPEAT_DELAY = 0.35
local REPEAT_INTERVAL = 0.15

local directionKeys = {
    up = true,
    down = true,
    left = true,
    right = true,

    w = true,
    s = true,
    a = true,
    d = true
}

-- 繰り返し入力の状態
local repeatKey = nil
local repeatElapsed = 0
local repeatStarted = false
local repeatSuppressed = false

local function clearRepeat()
    repeatKey = nil
    repeatElapsed = 0
    repeatStarted = false
    repeatSuppressed = false
end

-- 連続入力による長押し移動の自動有効化
local TAP_WINDOW = 1.0
local TAP_COUNT = 3

local tapDirection = nil
local tapTimes = {}

local directionAliases = {
    up = "up",
    w = "up",
    down = "down",
    s = "down",
    left = "left",
    a = "left",
    right = "right",
    d = "right"
}

local function clearTapHistory()
    tapDirection = nil
    tapTimes = {}
end

-- 手動で押し始めた入力だけを記録する。
-- 自動リピートからは呼び出さない。
local function recordManualPress(key)
    local state = require("core.state")
    local scene = require("core.scene")
    local menu = require("ui.menu")

    local direction = directionAliases[key]

    if not direction
        or menu.isOpen()
        or state.getTouchSetting("holdMovement") ~= false then
        clearTapHistory()
        return
    end

    local sceneId = scene.getCurrentId()
    local allowed = false

    if sceneId == "world" then
        allowed = require("field.world").canRepeatMovement()
    elseif sceneId == "dungeon" then
        allowed = require("dungeon.base").canRepeatMovement()
    end

    if not allowed then
        clearTapHistory()
        return
    end

    if tapDirection ~= direction then
        clearTapHistory()
        tapDirection = direction
    end

    local now = love.timer.getTime()

    -- 最初の入力から1秒を超えた記録を除外する。
    while #tapTimes > 0
        and now - tapTimes[1] > TAP_WINDOW do
        table.remove(tapTimes, 1)
    end

    table.insert(tapTimes, now)

    if #tapTimes >= TAP_COUNT then
        if state.setTouchSetting("holdMovement", true) then
            -- 3回目の入力ではリピートを開始しない。
            -- 解放後の次の押下から長押しを許可する。
            repeatKey = key
            repeatElapsed = 0
            repeatStarted = false
            repeatSuppressed = true
        end

        clearTapHistory()
    end
end

-- 現在の優先方式が入力中か確認する。
local function hasActiveInput()
    if inputMode == "keyboard" then
        return next(pressedKeys) ~= nil
    end

    if inputMode == "touch" then
        return next(pressedTouches) ~= nil
    end

    return false
end

-- 現在のシーンにキー入力を渡す。
local function dispatchKeypressed(key)
    local scene = require("core.scene")
    scene.keypressed(key)
end

-- 現在のシーンにキー解放を渡す。
local function dispatchKeyreleased(key)
    local scene = require("core.scene")
    scene.keyreleased(key)
end

-- 入力方式を切り替える。
-- 戻り値: 切り替わった場合 true
local function selectInputMode(mode)
    if inputMode == mode then
        return false
    end

    -- 別方式の入力が継続中なら切り替えない。
    if hasActiveInput() then
        return false
    end

    pressedKeys = {}
    pressedTouches = {}
    touchKeys = {}
    touchKeyCounts = {}

    clearRepeat()

    inputMode = mode

    return true
end

-- 現在押されている方向キーを取得する。
-- 複数方向が同時に押されている場合は繰り返さない。
local function getRepeatDirection()
    local found = nil

    for key in pairs(directionKeys) do
        local down = false

        if inputMode == "keyboard" then
            down = pressedKeys[key] == true
        elseif inputMode == "touch" then
            down = (touchKeyCounts[key] or 0) > 0
        end

        if down then
            if found then
                return nil
            end

            found = key
        end
    end

    return found
end

-- 長押しによる方向入力を更新する。
-- allowMovement: 現在の場面で連続移動を許可するか
-- holdMovementEnabled: 共通の長押し設定がONか
-- dtは入力間隔の計測だけに使用する。
function M.updateRepeat(dt, allowMovement, holdMovementEnabled)
    local key = getRepeatDirection()

    if not key then
        clearRepeat()
        return
    end

    if repeatKey ~= key then
        clearRepeat()
        repeatKey = key
    end

    -- キーボードとタッチに同じ設定を適用する。
    local enabled =
        allowMovement == true
        and holdMovementEnabled == true

    -- 無効になったときは、押し続けていても再開しない。
    -- 方向キーの解放後、改めて押す必要がある。
    if not enabled then
        repeatElapsed = 0
        repeatStarted = false
        repeatSuppressed = true
        return
    end

    if repeatSuppressed then
        return
    end

    repeatElapsed = repeatElapsed + dt

    local interval = REPEAT_INTERVAL
    if not repeatStarted then
        interval = REPEAT_DELAY
    end

    if repeatElapsed >= interval then
        repeatElapsed = 0
        repeatStarted = true

        -- 既存のシーン入力を再利用する。
        -- 移動やゲーム内時間はここでは処理しない。
        dispatchKeypressed(key)
    end
end

-- キーボード入力
function M.keypressed(key, isrepeat)
    if type(key) ~= "string" then
        return false, false
    end

    if blockedKeys[key] then
        return false, false
    end

    if pressedKeys[key] then
        return false, false
    end

    local switched = selectInputMode("keyboard")

    if inputMode ~= "keyboard" then
        return false, false
    end

    pressedKeys[key] = true

    -- LÖVEのキーリピートイベントは重複処理しない。
    if not isrepeat then
        recordManualPress(key)
        dispatchKeypressed(key)
    end

    return true, switched
end

-- キーボード解放
function M.keyreleased(key)
    if type(key) ~= "string" then
        return false
    end

    if blockedKeys[key] then
        blockedKeys[key] = nil
        return true
    end

    if not pressedKeys[key] then
        return false
    end

    pressedKeys[key] = nil

    if repeatKey == key then
        clearRepeat()
    end

    dispatchKeyreleased(key)

    return true
end

-- タッチ入力開始
-- keyは仮想キー名。ボタン外ならnil。
function M.touchpressed(id, key)
    if id == nil then
        return false, false
    end

    if blockedTouches[id] then
        return false, false
    end

    if pressedTouches[id] then
        return false, false
    end

    local switched = selectInputMode("touch")

    if inputMode ~= "touch" then
        return false, false
    end

    pressedTouches[id] = true

    if key then
        M.touchKeypressed(id, key)
    end

    return true, switched
end

-- タッチによる仮想キー押下
-- ダブルタップなどの追加操作にも使用できる。
function M.touchKeypressed(id, key)
    if inputMode ~= "touch"
        or not pressedTouches[id]
        or type(key) ~= "string" then
        return false
    end

    if touchKeys[id] then
        return false
    end

    touchKeys[id] = key

    local count = touchKeyCounts[key] or 0
    touchKeyCounts[key] = count + 1

    -- 最初の指が押したときだけキー入力を送る。
    if count == 0 then
        recordManualPress(key)
        dispatchKeypressed(key)
    end

    return true
end

-- タッチによる仮想キー押下
-- ダブルタップなどの追加操作にも使用できる。
function M.touchKeypressed(id, key)
    if inputMode ~= "touch"
        or not pressedTouches[id]
        or type(key) ~= "string" then
        return false
    end

    if touchKeys[id] then
        return false
    end

    touchKeys[id] = key

    local count = touchKeyCounts[key] or 0
    touchKeyCounts[key] = count + 1

    -- 最初の指が押したときだけキー入力を送る。
    if count == 0 then
        dispatchKeypressed(key)
    end

    return true
end

-- タッチ入力終了
function M.touchreleased(id)
    if id == nil then
        return false
    end

    if blockedTouches[id] then
        blockedTouches[id] = nil
        return true
    end

    if not pressedTouches[id] then
        return false
    end

    pressedTouches[id] = nil

    local key = touchKeys[id]

    if key then
        touchKeys[id] = nil

        local count = (touchKeyCounts[key] or 1) - 1

        if count <= 0 then
            touchKeyCounts[key] = nil

            if repeatKey == key then
                clearRepeat()
            end

            dispatchKeyreleased(key)
        else
            touchKeyCounts[key] = count
        end
    end

    return true
end

-- シーン切り替え時の状態クリア。
-- 入力方式そのものは変更しない。
function M.clearStates()
    -- 物理的に押されたままの入力を解放待ちにする。
    for key in pairs(pressedKeys) do
        blockedKeys[key] = true
    end

    for id in pairs(pressedTouches) do
        blockedTouches[id] = true
    end

    pressedKeys = {}
    pressedTouches = {}
    touchKeys = {}
    touchKeyCounts = {}

    clearRepeat()
    clearTapHistory()

    -- inputModeは維持する。
end

-- 現在の入力方式を取得する。
function M.getInputMode()
    return inputMode
end

-- キーが押されているか確認する。
function M.isKeyDown(key)
    return pressedKeys[key] == true
end

-- タッチIDが押されているか確認する。
function M.isTouchDown(id)
    return pressedTouches[id] == true
end

return M