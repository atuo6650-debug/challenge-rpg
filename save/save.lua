
-- save/save.lua
-- 地形変更方向の保存と読み込みを担当する。
local M = {}

local SAVE_PATH = "save/save.json"
local FORMAT_VERSION = 1

-- 使用できる方向か確認する。
function M.isValidLastTerrainDirection(direction)
    return direction == "east_west"
        or direction == "north_south"
end

-- 旧形式の方向確認。
-- field/world.lua の更新が完了するまで互換性を維持する。
function M.isValidNextTerrainDirection(direction)
    return M.isValidLastTerrainDirection(direction)
end

-- 保存先ディレクトリを作成してJSONを書き込む。
local function writeSave(content)
    if not love or not love.filesystem then
        return false, "filesystem_unavailable"
    end

    local directorySuccess = love.filesystem.createDirectory("save")

    if not directorySuccess then
        return false, "directory_creation_failed"
    end

    local success, message = love.filesystem.write(
        SAVE_PATH,
        content
    )

    if not success then
        return false, message
    end

    return true
end

-- JSONから指定された方向の項目を読み取る。
local function decodeDirection(content, key)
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
        '"' .. key .. '"%s*:%s*"([^"]+)"'
    )

    if not M.isValidLastTerrainDirection(direction) then
        return nil
    end

    return direction
end

-- 最後に使用した地形変更方向を読み込む。
-- 記録がない場合は nil を返す。
function M.loadLastTerrainDirection()
    if not love or not love.filesystem then
        return nil
    end

    local content = love.filesystem.read(SAVE_PATH)

    return decodeDirection(content, "lastTerrainDirection")
end

-- 最後に使用した地形変更方向を保存する。
function M.saveLastTerrainDirection(direction)
    if not M.isValidLastTerrainDirection(direction) then
        return false, "invalid_direction"
    end

    local content = string.format(
        '{\n  "formatVersion": %d,\n  "world": {\n    "lastTerrainDirection": "%s"\n  }\n}\n',
        FORMAT_VERSION,
        direction
    )

    return writeSave(content)
end

-- 最後に使用した地形変更方向の記録を消去する。
-- 現在の保存形式では world 内の地形変更方向だけを管理する。
function M.clearLastTerrainDirection()
    local content = string.format(
        '{\n  "formatVersion": %d,\n  "world": {}\n}\n',
        FORMAT_VERSION
    )

    return writeSave(content)
end

-- 旧形式のJSONから次回の方向を読み込む。
-- field/world.lua の更新が完了するまで互換性を維持する。
function M.loadNextTerrainDirection()
    if not love or not love.filesystem then
        return "east_west"
    end

    local content = love.filesystem.read(SAVE_PATH)
    local direction = decodeDirection(
        content,
        "nextTerrainDirection"
    )

    return direction or "east_west"
end

-- 旧形式の次回方向を保存する。
-- field/world.lua の更新が完了するまで互換性を維持する。
function M.saveNextTerrainDirection(direction)
    if not M.isValidNextTerrainDirection(direction) then
        return false, "invalid_direction"
    end

    local content = string.format(
        '{\n  "formatVersion": %d,\n  "world": {\n    "nextTerrainDirection": "%s"\n  }\n}\n',
        FORMAT_VERSION,
        direction
    )

    return writeSave(content)
end

return M
