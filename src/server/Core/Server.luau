local Sim = require("./SimulationService")
local Navigation = require("./Navigation")
local Server = {}
function Server.start(storage, remotes)
	local players = game:GetService("Players")
	local run = game:GetService("RunService")
	local d = require(storage.Shared.Sim.Runtime)
	local function emit(kind, msg)
		if kind == "StateSnapshot" then
			msg = d.snapshot.pack(msg)
		end
		remotes[kind]:FireAllClients(msg)
	end
	local sim = Sim.new(d, workspace:GetServerTimeNow(), { emit = emit, move = Navigation.new(d.map), log = warn })
	local joins = {}
	remotes.GetFullState.OnServerInvoke = function(player)
		local now = sim.time
		if joins[player] and now - joins[player] < 1 then
			return nil
		end
		joins[player] = now
		return sim:full()
	end
	remotes.Order.OnServerEvent:Connect(function(player, raw)
		local ok, res = pcall(sim.submit, sim, player.UserId, raw)
		if not ok then
			warn("WARN Order processing failed")
			return
		end
		remotes.OrderResult:FireClient(player, res)
	end)
	players.PlayerRemoving:Connect(function(player)
		sim.limits[player.UserId] = nil
		joins[player] = nil
	end)
	run.Heartbeat:Connect(function(dt)
		sim:advance(dt)
	end)
	return sim
end
return Server
