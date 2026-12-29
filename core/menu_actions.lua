-- core/menu_actions.lua
-- 共通メニューの選択結果を受け取り、対応する処理へ振り分ける。
--
-- メニュー項目の定義は data/menu_items.lua で管理する。
-- シーン固有の処理は register() で登録する。
-- UI画面の切り替え指示も、このファイルから返す。

local menuData = require("data.menu_items")
local state = require("core.state")

local M = {}

-- シーン固有の処理を登録する場所。
local registeredActions = {}

-- アクション処理を登録する。
-- actionId: data/menu_items.lua に登録した action 名
-- handler: 実際に処理を行う関数
function M.register(actionId, handler)
    if type(actionId) ~= "string" or actionId == "" then
        return false, "invalid_action_id"
    end

    if type(handler) ~= "function" then
        return false, "invalid_handler"
    end

    registeredActions[actionId] = handler

    return true
end

-- タッチ操作設定を切り替える。
local function toggleTouchSetting(item)
    local settingKey = item.settingKey

    if type(settingKey) ~= "string" then
        return false, "invalid_setting_key"
    end

    local value = state.getTouchSetting(settingKey)

    if type(value) ~= "boolean" then
        return false, "invalid_setting_value"
    end

    local changed = state.setTouchSetting(
        settingKey,
        not value
    )

    if not changed then
        return false, "setting_update_failed"
    end

    -- 長押し移動を無効にした場合は、
    -- 通知内容をUI側へ返す。
    if settingKey == "holdMovement" and value == true then
        return true, {
            type = "show_notice",
            message = "連続移動を無効にしました。"
        }
    end

    return true
end

-- バトル設定を変更する。
-- direction:
--   -1 = 左
--    1 = 右
local function adjustBattleSetting(item, direction)
    if direction ~= -1 and direction ~= 1 then
        return false, "invalid_direction"
    end

    local settingKey = item.settingKey
    local step = item.step
    local minValue = item.min
    local maxValue = item.max

    if type(settingKey) ~= "string"
        or type(step) ~= "number"
        or type(minValue) ~= "number"
        or type(maxValue) ~= "number" then
        return false, "invalid_setting_definition"
    end

    local value = state.getBattleSetting(settingKey)

    if type(value) ~= "number" then
        return false, "invalid_setting_value"
    end

    value = value + (step * direction)

    -- 設定範囲を超えた場合は反対側へ戻す。
    if value < minValue then
        value = maxValue
    elseif value > maxValue then
        value = minValue
    end

    local changed = state.setBattleSetting(
        settingKey,
        value
    )

    if not changed then
        return false, "setting_update_failed"
    end

    return true
end

-- メニュー項目IDから処理を実行する。
--
-- itemId: メニュー項目のID
-- context: 呼び出し元から渡されるシーン情報
-- direction: 左右操作の場合は -1 または 1
--
-- 戻り値:
--   成功時 true
--   失敗時 false, エラー理由
--
-- open_page / back_to_main はUI側で画面を切り替えるため、
-- true と画面切り替え情報を返す。
function M.execute(itemId, context, direction)
    if type(itemId) ~= "string" then
        return false, "invalid_item_id"
    end

    local item = menuData.items[itemId]

    if not item then
        return false, "menu_item_not_found"
    end

    local actionId = item.action

    if type(actionId) ~= "string" then
        return false, "invalid_action"
    end

    -- 設定画面を開く。
    if actionId == "open_page" then
        if type(item.targetPage) ~= "string" then
            return false, "invalid_target_page"
        end

        return true, {
            type = "open_page",
            page = item.targetPage
        }
    end

    -- 設定画面から通常メニューへ戻る。
    if actionId == "back_to_main" then
        return true, {
            type = "back_to_main"
        }
    end

    -- タッチ操作設定を切り替える。
    if actionId == "toggle_touch_setting" then
        return toggleTouchSetting(item)
    end

    -- バトル設定を変更する。
    if actionId == "adjust_battle_setting" then
        return adjustBattleSetting(item, direction)
    end

    -- シーン固有の処理を実行する。
    local handler = registeredActions[actionId]

    if not handler then
        return false, "action_not_registered"
    end

    return handler(context, item, direction)
end

return M