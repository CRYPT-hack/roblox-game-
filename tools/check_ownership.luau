-- Compare immutable revisions, or use HEAD --cached to check only staged changes.
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")
local policy = serde.decode("json", fs.readFile("ownership.json"))
local base, head, flag, session = table.unpack(process.args)
assert(
	#process.args == 4 and flag == "--as" and session:match("^c[1234]$"),
	"usage: lune run tools/check_ownership <base> <head|--cached> --as c1|c2|c3|c4"
)

local function git(...)
	local result = process.exec("git", { ... })
	assert(result.ok, result.stderr)
	return result.stdout
end
local function revision(ref)
	return (git("rev-parse", "--verify", "--end-of-options", ref .. "^{commit}"):gsub("%s+$", ""))
end
local function ownerOf(path)
	local owner, longest = "unowned", 0
	for prefix, name in policy.owners do
		if #prefix > longest and (path == prefix or (prefix:sub(-1) == "/" and path:sub(1, #prefix) == prefix)) then
			owner, longest = name, #prefix
		end
	end
	return owner
end

base = revision(base)
local staged = head == "--cached"
if not staged then
	head = revision(head)
end
-- No rename folding. Both old and new names must belong to the session.
local paths = git("diff", "--name-only", "-z", "--no-renames", base, head, "--")
local function entries(ref)
	local byPath = {}
	for attr, path in git("ls-tree", "-r", "-z", ref):gmatch("([^\t%z]+)\t([^%z]+)") do
		byPath[path] = attr
	end
	return byPath
end
local exceptions = {}
if not staged and session == "c1" then
	for _, rule in policy.exceptions do
		if rule.owner == session and rule.task == "M0-C1-01" and rule.may_create == "**/.gitkeep" then
			-- Only allow newly added empty blobs from the single skeleton commit.
			local commits = git("log", "--format=%H", "--no-merges", "--grep=^M0-C1-01 ", base .. ".." .. head, "--")
			local sha = commits:match("^(%x+)%s*$")
			if not sha then
				break
			end
			local added =
				git("diff-tree", "--root", "--no-commit-id", "-r", "--diff-filter=A", "--name-only", "-z", sha)
			local original = entries(sha)
			local empty = git("hash-object", "--stdin"):match("^%x+")
			for path in added:gmatch("[^%z]+") do
				if path:match("/%.gitkeep$") and original[path] == "100644 blob " .. empty then
					exceptions[path] = empty
				end
			end
		end
	end
end
local denied, total = 0, 0
local before, after
if next(exceptions) then
	before, after = entries(base), entries(head)
end
for path in paths:gmatch("[^%z]+") do
	local owner = ownerOf(path)
	local allowed = owner == session
	local note = ""
	if
		not allowed
		and owner ~= "unowned"
		and exceptions[path]
		and not before[path]
		and after[path] == "100644 blob " .. exceptions[path]
	then
		allowed = true
		note = " (M0-C1-01 empty placeholder)"
	end
	if not allowed then
		denied += 1
	end
	total += 1
	print(string.format("%s %s %s%s", if allowed then "OK" else "DENY", owner, path, note))
end
print(string.format("%d changed paths, %d violations as %s", total, denied, session))
if denied > 0 then
	process.exit(1)
end
