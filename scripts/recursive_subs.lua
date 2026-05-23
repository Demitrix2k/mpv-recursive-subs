local msg = require('mp.msg')
local options = require('mp.options')
local utils = require('mp.utils')

local o = {
    enabled = true,
    max_depth = 4,
    max_files = 800,
    extensions = "srt,ass,ssa,vtt,sub,smi,sup,idx,usf",
    load_all_matches = false,
}

options.read_options(o, "recursive_subs")

local function split_csv(s)
    local out = {}
    for part in string.gmatch(s or "", "[^,]+") do
        local v = string.lower((part:gsub("^%s+", ""):gsub("%s+$", "")))
        if v ~= "" then
            out[v] = true
        end
    end
    return out
end

local allowed_exts = split_csv(o.extensions)

local function is_local_path(path)
    return path and path ~= "" and not string.match(path, "^[%a][%w+.-]*://")
end

local function basename_without_ext(filename)
    return (filename:gsub("%.[^%.]+$", ""))
end

local function parent_dir_name(path)
    local p = path:gsub("/+$", "")
    local parent = p:match("/([^/]+)/[^/]+$")
    return parent or ""
end

local function extension(filename)
    return string.lower((filename:match("%.([^%.]+)$") or ""))
end

local function path_join(a, b)
    if a:sub(-1) == "/" then
        return a .. b
    end
    return a .. "/" .. b
end

local function lower(s)
    return string.lower(s or "")
end

local function is_subtitle_dir_name(name)
    local n = lower(name)
    return n == "sub" or n == "subs" or n == "subtitle" or n == "subtitles"
end

local function find_subtitle_roots(video_dir)
    local roots = { video_dir }
    local dirs = utils.readdir(video_dir, "dirs") or {}
    for _, d in ipairs(dirs) do
        if d ~= "." and d ~= ".." and is_subtitle_dir_name(d) then
            roots[#roots + 1] = path_join(video_dir, d)
        end
    end
    return roots
end

local function collect_sub_files(root, depth, out, seen)
    if depth > o.max_depth or #out >= o.max_files or seen[root] then
        return
    end
    seen[root] = true

    local files = utils.readdir(root, "files") or {}
    local dirs = utils.readdir(root, "dirs") or {}

    for _, f in ipairs(files) do
        if #out >= o.max_files then
            return
        end
        if allowed_exts[extension(f)] then
            out[#out + 1] = path_join(root, f)
        end
    end

    for _, d in ipairs(dirs) do
        if d ~= "." and d ~= ".." then
            collect_sub_files(path_join(root, d), depth + 1, out, seen)
        end
    end
end

local function get_loaded_external_subs()
    local loaded = {}
    local tracks = mp.get_property_native("track-list") or {}
    for _, tr in ipairs(tracks) do
        if tr.type == "sub" and tr.external and tr["external-filename"] then
            loaded[tr["external-filename"]] = true
        end
    end
    return loaded
end

local function score_match(video_base_l, sub_path)
    local sub_name = sub_path:match("([^/]+)$") or sub_path
    local sub_base_l = lower(basename_without_ext(sub_name))
    local parent_l = lower(parent_dir_name(sub_path))

    if parent_l == video_base_l then
        return 180
    end

    if sub_base_l == video_base_l then
        return 200
    end
    if sub_base_l:match("^" .. video_base_l:gsub("([%^%$%(%)%%%.%[%]%*%+%-%?])", "%%%1") .. "[%.%-% _]") then
        return 100
    end
    return -1
end

local function load_recursive_matching_subs()
    if not o.enabled then
        return
    end

    local path = mp.get_property("path")
    if not is_local_path(path) then
        return
    end

    local dir, filename = utils.split_path(path)
    if not dir or dir == "" or not filename or filename == "" then
        return
    end

    local video_base_l = lower(basename_without_ext(filename))
    local roots = find_subtitle_roots(dir)
    local all_subs = {}
    local seen = {}

    for _, root in ipairs(roots) do
        collect_sub_files(root, 0, all_subs, seen)
    end

    local loaded = get_loaded_external_subs()
    local matches = {}
    for _, sub_path in ipairs(all_subs) do
        local score = score_match(video_base_l, sub_path)
        if score >= 0 and not loaded[sub_path] then
            matches[#matches + 1] = { path = sub_path, score = score }
        end
    end

    if #matches == 0 then
        return
    end

    table.sort(matches, function(a, b)
        if a.score == b.score then
            return a.path < b.path
        end
        return a.score > b.score
    end)

    local loaded_count = 0
    for i, m in ipairs(matches) do
        if i > 1 and not o.load_all_matches then
            break
        end
        mp.commandv("sub-add", m.path, "auto")
        loaded_count = loaded_count + 1
    end

    if loaded_count > 0 then
        msg.info(string.format("recursive_subs: loaded %d subtitle(s)", loaded_count))
    end
end

mp.register_event("file-loaded", function()
    local ok, err = pcall(load_recursive_matching_subs)
    if not ok then
        msg.error("recursive_subs failed: " .. tostring(err))
    end
end)
