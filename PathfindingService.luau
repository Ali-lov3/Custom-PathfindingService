local players = game:GetService("Players")
local tweens = game:GetService("TweenService")
local lplr = players.LocalPlayer

local grid, radius, maxJump = 2.5, 1.5, 12
local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

local function getKey(v)
    return math.round(v.X/grid) .. "," .. math.round(v.Y/grid) .. "," .. math.round(v.Z/grid)
end

local function push(h, k, f)
    table.insert(h, k)
    local i = #h
    while i > 1 and f[h[i]] < f[h[math.floor(i/2)]] do
        local p = math.floor(i/2)
        h[i], h[p] = h[p], h[i]
        i = p
    end
end

local function pop(h, f)
    local r = h[1]
    h[1] = h[#h]
    table.remove(h)
    local i, s = 1, #h
    while true do
        local m, l, ri = i, 2*i, 2*i+1
        if l <= s and f[h[l]] < f[h[m]] then m = l end
        if ri <= s and f[h[ri]] < f[h[m]] then m = ri end
        if m == i then break end
        h[i], h[m] = h[m], h[i]
        i = m
    end
    return r
end

local dirs = {
    {Vector3.new(grid,0,0), grid}, {Vector3.new(-grid,0,0), grid},
    {Vector3.new(0,0,grid), grid}, {Vector3.new(0,0,-grid), grid},
    {Vector3.new(grid,0,grid), grid*1.414}, {Vector3.new(-grid,0,-grid), grid*1.414},
    {Vector3.new(grid,0,-grid), grid*1.414}, {Vector3.new(-grid,0,grid), grid*1.414}
}

local function findPath(start, dest)
    params.FilterDescendantsInstances = {lplr.Character}
    local open, closed, cameFrom, g, f, heap = {}, {}, {}, {}, {}, {}
    local sKey = getKey(start)
    
    open[sKey] = start
    g[sKey] = 0
    f[sKey] = (start - dest).Magnitude
    push(heap, sKey, f)
    
    local runs = 0
    while #heap > 0 do
        runs = runs + 1
        if runs > 10000 then break end
        if runs % 600 == 0 then task.wait() end
        
        local currKey = pop(heap, f)
        if closed[currKey] then continue end
        local currPos = open[currKey]
        
        if (currPos - dest).Magnitude <= grid * 2 then
            local path, c = {}, currKey
            while cameFrom[c] do
                table.insert(path, 1, cameFrom[c].pos)
                c = cameFrom[c].key
            end
            table.insert(path, dest)
            return path
        end
        
        closed[currKey] = true
        
        for _, dInfo in ipairs(dirs) do
            local tgtNode = currPos + dInfo[1]
            local ray = workspace:Raycast(tgtNode + Vector3.new(0, maxJump, 0), Vector3.new(0, -(maxJump + 10), 0), params)
            
            if ray then
                local nodePos = ray.Position + Vector3.new(0, 2.5, 0)
                local nodeKey = getKey(nodePos)
                
                if not closed[nodeKey] then
                    local vec = nodePos - currPos
                    if math.abs(vec.Y) <= maxJump then
                        local hit = workspace:Spherecast(currPos, radius, vec, params)
                        if hit and not workspace:Spherecast(currPos + Vector3.new(0, maxJump * 0.8, 0), radius, vec, params) then
                            hit = nil
                        end
                        
                        if not hit then
                            local tg = g[currKey] + dInfo[2] + math.abs(vec.Y) * 1.5
                            if tg < (g[nodeKey] or math.huge) then
                                cameFrom[nodeKey] = {key = currKey, pos = currPos}
                                g[nodeKey] = tg
                                f[nodeKey] = tg + (nodePos - dest).Magnitude * 1.05
                                open[nodeKey] = nodePos
                                push(heap, nodeKey, f)
                            end
                        end
                    end
                end
            end
        end
    end
    return {}
end

local function smooth(path)
    if #path <= 2 then return path end
    local sm, i = {path[1]}, 1
    while i < #path do
        local n = #path
        while n > i + 1 do
            local s, t = path[i], path[n]
            local vec = t - s
            local hit = workspace:Spherecast(s, radius, vec, params)
            if hit and not workspace:Spherecast(s + Vector3.new(0, maxJump * 0.8, 0), radius, vec, params) then
                hit = nil
            end
            if not hit then break end
            n = n - 1
        end
        table.insert(sm, path[n])
        i = n
    end
    return sm
end

_G.GetPath = function(startPos, endPos)
    return smooth(findPath(startPos, endPos))
end
