
-- save/save.lua
-- 現在は nextTerrainDirection の保存と読み込みだけを担当する。
local M = {}

local SAVE_PATH = "save/save.json"
local DEFAULT_DIRECTION = "east_west"
local FORMAT_VERSION = 1

-- 使用できる方向か確認する。
function M.isValidNextTerrainDirection(direction)
    return direction == "east_west"
        or direction == "north_south"
end

-- JSON文字列から次回の地形変更方向を読み取る。
-- 現在の保存形式に必要な項目だけを読み取る。
local function decodeDirection(content)
    if type(content) ~= "string" then
        return nil
    end

    local version = tonumber(
        content:match('"formatVersion"%s*:%s*(%d+)')
    )

    if version ~= FORMAT_VERSION then
        return nil
    end

    local direction = content:match(
        '"nextTerrainDirection"%s*:%s*"([^"]+)"'
    )

    if not M.isValidNextTerrainDirection(direction) then
        return nil
    end

    return direction
end

-- 次回の地形変更方向を読み込む。
-- 読み込めない場合は初期値を使用する。
function M.loadNextTerrainDirection()
    if not love or not love.filesystem then
        return DEFAULT_DIRECTION
    end

    local content = love.filesystem.read(SAVE_PATH)
    local direction = decodeDirection(content)

    if direction then
        return direction
    end

    return DEFAULT_DIRECTION
end

-- 次回の地形変更方向を保存する。
function M.saveNextTerrainDirection(direction)
    if not M.isValidNextTerrainDirection(direction) then
        return false, "invalid_direction"
    end

    if not love or not love.filesystem then
        return false, "filesystem_unavailable"
    end

    local directorySuccess = love.filesystem.createDirectory("save")

    if not directorySuccess then
        return false, "directory_creation_failed"
    end

    local content = string.format(
        '{\n  "formatVersion": %d,\n  "world": {\n    "nextTerrainDirection": "%s"\n  }\n}\n',
        FORMAT_VERSION,
        direction
    )

    local success, message = love.filesystem.write(
        SAVE_PATH,
        content
    )

    if not success then
        return false, message
    end

    return true
end

return M
