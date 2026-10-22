-- ReplicatedStorage.Scavenger.MapConfig (presentation only; gameplay Config is unchanged).
return {
	Enabled = true,
	-- Bounds measured from Workspace.Model, including the surrounding grounds.
	Min = Vector2.new(-583.763565, -60.298462),
	Max = Vector2.new(389.939133, 446.944214),
	PlaneY = -130.668076,
	PlayableY = Vector2.new(-150, -40), -- excludes the elevated waiting platform
	GeometryOrigin = Vector3.new(-96.912216, -130.668076, 193.322876),
	GeometryScale = 0.01,
	Image = "", -- optional uploaded north-up image, same bounds/aspect, no padding
	MarkerTag = "SOOMapMarker",
	ToggleKey = Enum.KeyCode.M,
	GamepadKey = Enum.KeyCode.ButtonY, -- L3 is Sprint; R3 is Roblox camera zoom
	CloseGamepadKey = Enum.KeyCode.ButtonB,
	PlayerUpdateSeconds = 0.075,
	MarkerUpdateSeconds = 0.3,
	RegistryUpdateSeconds = 0.5,
	MinimapSpan = 240, -- studs vertically and horizontally
	MaxZoom = 4,
	Kinds = {
		Extraction = {Symbol="E", Color=Color3.fromRGB(124,231,175), Label="Extraction"},
		Medical = {Symbol="+", Color=Color3.fromRGB(245,155,150), Label="Medical supplies"},
		Excavation = {Symbol="X", Color=Color3.fromRGB(255,196,94), Label="Excavation"},
		Landmark = {Symbol="◆", Color=Color3.fromRGB(211,219,205), Label="Landmark"},
		Boss = {Symbol="!", Color=Color3.fromRGB(255,130,100), Label="Boss arena"},
		Loot = {Symbol="L", Color=Color3.fromRGB(255,196,94), Label="Known cache"},
	},
}
