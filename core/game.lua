-- core/game.lua
-- ゲーム開始時の初期化を担当する。
-- シーンの切り替えや描画は行わない。

local state = require("core.state")
local battle = require("battle.battle")
local enemies = require("data.enemy")

local M = {}

-- ニューゲーム用の主人公を生成する。
function M.newGame()
    local playerUnit = battle.createUnit(enemies.hero)
    state.setPlayerUnit(playerUnit)
end

return M