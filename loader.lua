--!nocheck
--[[
    RPBRCv1 loader

    Resolves the pinned commit for the payload, downloads it, verifies it
    compiles, caches it, and falls back to the cache or the branch tip when
    GitHub is unreachable.

    No key system, no telemetry.
]]

local REPO   = "ryuzrx/RPBRCv1"
local BRANCH = "main"
local PAYLOAD = "RPBRCv1.lua"
local CACHE   = "rpbrc/RPBRCv1.lua"
local MARKER  = "RPBRCv1"

local RAW = "https://raw.githubusercontent.com/" .. REPO .. "/"
local API = "https://api.github.com/repos/" .. REPO .. "/branches/" .. BRANCH

local function notify(text)
    pcall(function()
        game:GetService("StarterGui"):SetCore("SendNotification", {
            Title = "RPBRCv1",
            Text = tostring(text),
            Duration = 5,
        })
    end)
end

local request = request or http_request or (syn and syn.request)

local function get(url)
    if request then
        local ok, res = pcall(request, {
            Url = url,
            Method = "GET",
            Headers = { ["User-Agent"] = "RPBRCv1-loader" },
        })
        if ok and type(res) == "table" then
            local status = tonumber(res.StatusCode) or 200
            if status >= 200 and status < 300 and type(res.Body) == "string" and res.Body ~= "" then
                return res.Body
            end
        end
    end
    local ok, body = pcall(function() return game:HttpGet(url, true) end)
    if ok and type(body) == "string" and body ~= "" and body ~= "404: Not Found" then
        return body
    end
    return nil
end

local function json(url)
    local body = get(url)
    if not body then return nil end
    local ok, data = pcall(function()
        return game:GetService("HttpService"):JSONDecode(body)
    end)
    if ok and type(data) == "table" then return data end
    return nil
end

-- resolve the branch head so a given push is reproducible
local commit
local branch = json(API)
if branch and type(branch.commit) == "table"
    and type(branch.commit.sha) == "string"
    and #branch.commit.sha == 40
    and branch.commit.sha:match("^%x+$") then
    commit = branch.commit.sha
end

local urls = {}
if commit then table.insert(urls, RAW .. commit .. "/" .. PAYLOAD) end
table.insert(urls, RAW .. BRANCH .. "/" .. PAYLOAD)

local function valid(source)
    if type(source) ~= "string" or source == "" then return false end
    if not source:find(MARKER, 1, true) then return false end
    return loadstring(source, "RPBRCv1-check") ~= nil
end

local source
for _, url in ipairs(urls) do
    for attempt = 1, 3 do
        local body = get(url)
        if valid(body) then
            source = body
            break
        end
        if attempt < 3 then task.wait(attempt) end
    end
    if source then break end
end

if not source then
    local ok, cached = pcall(readfile, CACHE)
    if ok and valid(cached) then
        source = cached
        notify("GitHub unreachable — using cached build")
    end
end

if not source then
    notify("Download failed — check your connection")
    error("RPBRCv1: could not download or read " .. PAYLOAD, 0)
end

pcall(function()
    if not isfolder("rpbrc") then makefolder("rpbrc") end
    writefile(CACHE, source)
end)

local chunk, compileError = loadstring(source, "RPBRCv1")
if not chunk then
    notify("Compile failed — see console")
    error("RPBRCv1: " .. tostring(compileError), 0)
end

local ok, err = xpcall(chunk, function(message)
    local trace
    pcall(function() trace = debug.traceback(tostring(message), 2) end)
    return trace or tostring(message)
end)

if not ok then
    notify("Runtime error — see console")
    warn(err)
end
