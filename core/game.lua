-- core/game.lua
-- ゲーム開始時の初期化を担当する。
-- シーンの切り替えや描画は行わない。

local state = require("core.state")
local battle = require("battle.battle")
local enemies = require("data.enemy")
local world = require("field.world")

local M = {}

-- ニューゲームを開始する。
-- ゲーム進行状態とワールドマップを初期化し、
-- 新しい主人公を生成する。
--
-- 成功: true
-- 失敗: false, エラー理由
function M.newGame()
    -- ワールドマップを初期化する。
    local success, result = world.resetForNewGame()

    if not success then
        return false, result
    end

    -- 世界時間とプレイヤー情報を初期化する。
    -- 設定メニューで変更した設定は維持される。
    state.resetProgress()

    -- 新しい主人公を生成する。
    local playerUnit = battle.createUnit(enemies.hero)

    if not playerUnit then
        return false, "player_creation_failed"
    end

    state.setPlayerUnit(playerUnit)

    return true
end

return M