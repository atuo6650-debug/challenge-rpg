-- data/scene_menus.lua
-- シーンごとに使用するメニュー項目を管理する。
--
-- ここにはメニュー項目のIDだけを登録する。
-- 項目の名称や実行処理は data/menu_items.lua で管理する。

local M = {}

-- シーンごとのメニュー構成
M.scenes = {

    -- ワールドマップ
    world = {
        "touch_settings",
        "battle_settings",
        "main_menu"
    },

    -- 通常ダンジョン
    dungeon = {
        "return_town",
        "return_world",
        "touch_settings",
        "battle_settings",
        "main_menu"
    },

    -- 最終ダンジョン
    final_dungeon = {
        "return_world",
        "touch_settings",
        "battle_settings",
        "main_menu"
    },

    -- 町
    town = {
        "return_world",
        "touch_settings",
        "battle_settings",
        "main_menu"
    }
}

return M