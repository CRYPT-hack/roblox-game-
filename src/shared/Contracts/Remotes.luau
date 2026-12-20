--!strict
-- Remote name -> class to instantiate under ReplicatedStorage.Remotes.
return table.freeze({
	Order = "RemoteEvent",
	OrderResult = "RemoteEvent",
	RouteChanged = "RemoteEvent",
	WeatherChanged = "RemoteEvent",
	MissionEvent = "RemoteEvent",
	StateSnapshot = "UnreliableRemoteEvent",
	GetFullState = "RemoteFunction",
})
