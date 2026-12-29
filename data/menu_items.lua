/-- data/menu_items.lua
-- 全メニュー項目の定義を管理する。
--
-- このファイルには実行処理を書かない。
-- action に処理の識別子を登録し、
-- 実際の処理は共通メニュー処理側で行う。

local M = {}

-- 全メニュー項目
M.items = {

    -- 通常メニュー
    return_town = {
        id = "return_town",
        label = "拠点へ戻る",
        action = "return_town"
    },

    return_world = {
        id = "return_world",
        label = "ワールドマップへ戻る",
        action = "return_world"
    },

    main_menu = {
        id = "main_menu",
        label = "メイン画面へ移動",
        action = "open_page",
        targetPage = "main_menu_confirm"
    },

    touch_settings = {
        id = "touch_settings",
        label = "タッチ操作設定",
        action = "open_page",
        targetPage = "touch_settings"
    },

    battle_settings = {
        id = "battle_settings",
        label = "バトル設定",
        action = "open_page",
        targetPage = "battle_settings"
    },

    -- タッチ操作設定
    holdMovement = {
        id = "holdMovement",
        label = "長押し移動",
        action = "toggle_touch_setting",
        settingKey = "holdMovement"
    },

    showButtons = {
        id = "showButtons",
        label = "タッチボタン表示",
        action = "toggle_touch_setting",
        settingKey = "showButtons"
    },

    -- バトル設定
    battleSpeedLevel = {
        id = "battleSpeedLevel",
        label = "戦闘速度",
        action = "adjust_battle_setting",
        settingKey = "battleSpeedLevel",
        step = 1,
        min = 1,
        max = 4
    },

    hpAutoSlowdownThreshold = {
        id = "hpAutoSlowdownThreshold",
        label = "HP自動減速基準",
        action = "adjust_battle_setting",
        settingKey = "hpAutoSlowdownThreshold",
        step = 5,
        min = 5,
        max = 45
    },

    -- 設定画面から戻る
    back = {
        id = "back",
        label = "戻る",
        action = "back_to_main"
    },

    confirm_main_menu = {
        id = "confirm_main_menu",
        label = "メイン画面へ移動する",
        action = "return_main_menu"
    },

    cancel_main_menu = {
        id = "cancel_main_menu",
        label = "キャンセル",
        action = "back_to_main"
    },
    
}

-- 設定画面の構成
M.pages = {

    touch_settings = {
        title = "タッチ操作設定",
        itemIds = {
            "holdMovement",
            "showButtons",
            "back"
        }
    },

    battle_settings = {
        title = "バトル設定",
        itemIds = {
            "battleSpeedLevel",
            "hpAutoSlowdownThreshold",
            "back"
        }
    },
    main_menu_confirm = {
        title = "メイン画面へ移動",
        description = "未保存の進行状況は失われます。",
        itemIds = {
            "confirm_main_menu",
            "cancel_main_menu"
        }
    },
    
}

-- 戦闘速度の表示名
M.battleSpeedLabels = {
    [1] = "最低（0.4秒）",
    [2] = "速い（0.2秒）",
    [3] = "さらに速い（0.1秒）",
    [4] = "最高（0.05秒）"
}

return M