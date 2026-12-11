
-- util/random.lua
-- 乱数とランダムな並び替えを管理する。

local M = {}

-- LÖVE2Dの乱数機能を優先する。
-- LÖVE2D以外でのテストではmath.randomを使用する。
local function getRandom(min, max)
    if love and love.math and love.math.random then
        return love.math.random(min, max)
    end

    return math.random(min, max)
end

-- 指定範囲の整数をランダムに取得する。
function M.range(min, max)
    if type(min) ~= "number"
        or type(max) ~= "number"
        or min > max then
        return nil
    end

    return getRandom(min, max)
end

-- 配列をシャッフルした新しい配列を返す。
-- 元の配列は変更しない。
function M.shuffle(source)
    if type(source) ~= "table" then
        return {}
    end

    local result = {}

    for i, value in ipairs(source) do
        result[i] = value
    end

    -- Fisher-Yates shuffle
    for i = #result, 2, -1 do
        local j = getRandom(1, i)

        result[i], result[j] =
            result[j], result[i]
    end

    return result
end

-- 配列からランダムに1つ選択する。
function M.choice(source)
    if type(source) ~= "table"
        or #source == 0 then
        return nil
    end

    local index = getRandom(1, #source)

    return source[index]
end

return M
