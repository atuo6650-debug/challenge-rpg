
-- core/state.lua: 今後、ゲーム進行状況、プレイヤーデータ、共有状態を保持する責務。
local M = {}

-- 世界時間モジュールの読み込み
local time = require("core.time")

-- ゲーム状態
M.worldTime = {
    totalSeconds = 0  -- 初期時間: Y1/1 00:00:00 = 0秒
}

-- シーン間で共有するプレイヤーの実体。
-- 座標は各シーンで管理する。
local playerUnit = nil

-- タッチ操作設定。
-- シーンを切り替えても設定値を共有する。
local touchSettings = {
    holdMovement = false,
    showButtons = true
}

-- バトル設定。
-- シーンや戦闘を切り替えても設定値を維持する。
-- battleSpeedLevel:
--   1 = 最低速度（0.4秒ごとに1 tick）
--   2 = 速い（0.2秒ごとに1 tick）
--   3 = さらに速い（0.1秒ごとに1 tick）
--   4 = 最高速度（0.05秒ごとに1 tick）
local battleSettings = {
    battleSpeedLevel = 1,
    hpAutoSlowdownThreshold = 20
}

-- タッチ操作設定を取得する。
-- 未登録の設定名の場合は nil を返す。
function M.getTouchSetting(key)
    return touchSettings[key]
end

-- タッチ操作設定を変更する。
-- 登録済みの設定名と boolean 型の値だけを受け付ける。
function M.setTouchSetting(key, value)
    if touchSettings[key] == nil then
        return false
    end

    if type(value) ~= "boolean" then
        return false
    end

    touchSettings[key] = value

    return true
end

-- バトル設定を取得する。
-- 未登録の設定名の場合は nil を返す。
function M.getBattleSetting(key)
    return battleSettings[key]
end

-- バトル設定を変更する。
-- 設定名ごとに許可された値だけを受け付ける。
function M.setBattleSetting(key, value)
    if key == "battleSpeedLevel" then
        if type(value) ~= "number"
            or value % 1 ~= 0
            or value < 1
            or value > 4 then
            return false
        end

    elseif key == "hpAutoSlowdownThreshold" then
        if type(value) ~= "number"
            or value % 5 ~= 0
            or value < 5
            or value > 45 then
            return false
        end

    else
        return false
    end

    battleSettings[key] = value

    return true
end

--- 共有プレイヤーを取得する
-- @return table|nil プレイヤーの実体
function M.getPlayerUnit()
    return playerUnit
end

--- 共有プレイヤーを設定する
-- @param unit table プレイヤーの実体
function M.setPlayerUnit(unit)
    playerUnit = unit
end

--- ニューゲーム開始時にゲーム進行状態を初期化する。
-- 設定メニューで変更した設定は維持する。
function M.resetProgress()
    -- 世界時間を初期値に戻す。
    M.worldTime.totalSeconds = 0

    -- プレイヤー情報を初期化する。
    playerUnit = nil
end

--- 世界時間を進める
-- @param seconds 進める秒数
function M.advanceWorldTime(seconds)
    M.worldTime.totalSeconds = M.worldTime.totalSeconds + seconds
end

--- 現在の世界時間を年月日時分秒で取得
-- @return table {year, month, day, hour, minute, second}
function M.getWorldDateTime()
    return time.secondsToDatetime(M.worldTime.totalSeconds)
end

--- 現在の季節を取得
-- @return string 季節名 ("春", "夏", "秋", "冬")
function M.getCurrentSeason()
    return time.getSeason(M.worldTime.totalSeconds)
end

--- 現在の昼夜を取得
-- @return string 昼夜 ("昼", "夜")
function M.getCurrentDayPeriod()
    return time.getDayPeriod(M.worldTime.totalSeconds)
end

--- 世界時間を設定 (デバッグ用)
-- @param year 年
-- @param month 月
-- @param day 日
-- @param hour 時
-- @param minute 分
-- @param second 秒
function M.setWorldTime(year, month, day, hour, minute, second)
    M.worldTime.totalSeconds = time.datetimeToSeconds(year, month, day, hour, minute, second)
end

return M
