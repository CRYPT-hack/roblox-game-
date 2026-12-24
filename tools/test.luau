-- Run from the repo root. Each spec returns a table of named, zero-argument cases.
-- Start a fresh VM per file to isolate module caches and globals.
local fs = require("@lune/fs")
local process = require("@lune/process")
local root = "src/tests/unit"
local function sortedKeys(t)
	local names = {}
	for name in t do
		table.insert(names, name)
	end
	table.sort(names)
	return names
end

local function runSpec(path)
	local cases = require("../" .. path:gsub("%.luau$", ""))
	assert(type(cases) == "table" and next(cases) ~= nil, "empty or invalid spec")
	local failed = false
	for _, name in sortedKeys(cases) do
		local ok, err = pcall(cases[name])
		if ok then
			print("PASS " .. path .. " " .. name)
		else
			failed = true
			print("FAIL " .. path .. " " .. name .. ": " .. tostring(err))
		end
	end
	if failed then
		process.exit(1)
	end
end

if process.args[1] == "--spec" then
	runSpec(process.args[2])
	return
end

local function walk(path, visit)
	local names = fs.readDir(path)
	table.sort(names)
	for _, name in names do
		local child = path .. "/" .. name
		if fs.isDir(child) then
			walk(child, visit)
		else
			visit(child)
		end
	end
end

local violations = 0
local files = 0
local patterns = { "game", "workspace", "Instance%s*%.%s*new", "Vector3", "CFrame", "task%s*%.%s*wait" }
local audited = { "Contracts", "Config", "Sim", "Ocean", "ShipPhysics" }
if fs.isDir("src/shared/Combat") then
	table.insert(audited, "Combat")
end
for _, dir in audited do
	walk("src/shared/" .. dir, function(path)
		if not path:match("%.luau?$") then
			return
		end
		files += 1
		local source = fs.readFile(path)
		for _, pattern in patterns do
			local pos = source:find("%f[%w_]" .. pattern .. "%f[^%w_]")
			if pos then
				local _, lines = source:sub(1, pos):gsub("\n", "")
				print(string.format("FAIL %s purity: line %d contains %s", path, lines + 1, pattern))
				violations += 1
			end
		end
	end)
end
if violations == 0 then
	print(string.format("PASS src/shared purity (%d files)", files))
end

local specs, failed = 0, 0
walk(root, function(path)
	if not path:match("%.spec%.luau$") then
		return
	end
	specs += 1
	local result = process.exec("lune", { "run", "tools/test", "--spec", path })
	if #result.stdout > 0 then
		print(result.stdout:gsub("%s+$", "") :: string)
	end
	if not result.ok then
		failed += 1
		if #result.stderr > 0 or #result.stdout == 0 then
			print("FAIL " .. path .. " load/run: " .. result.stderr)
		end
	end
end)
print(string.format("%d spec files, %d failed, %d purity violations", specs, failed, violations))
if specs == 0 or failed > 0 or violations > 0 then
	process.exit(1)
end
