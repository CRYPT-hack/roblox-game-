local order = game:GetService("ReplicatedStorage"):WaitForChild("Remotes"):WaitForChild("Order")
order.OnServerEvent:Connect(function(player, msg)
	if type(msg) == "table" and msg.kind == "SetRoute" then
		print("[RouteTrace] server received", player.UserId, workspace:GetServerTimeNow())
	end
end)
