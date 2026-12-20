--!strict
local Expect = {}

function Expect.eq(actual: any, expected: any)
	if actual ~= expected then
		error(string.format("expected %s, got %s", tostring(expected), tostring(actual)), 2)
	end
end

function Expect.near(a: number, b: number, tol: number)
	if not (math.abs(a - b) <= tol) then
		error(string.format("expected %.14g +/- %.6g, got %.14g", b, tol, a), 2)
	end
end

function Expect.truthy(value: any)
	if not value then
		error("expected truthy, got " .. tostring(value), 2)
	end
end

function Expect.errors(fn: () -> ())
	if pcall(fn) then
		error("expected an error", 2)
	end
end

return table.freeze(Expect)
