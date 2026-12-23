-- Both places must run the same version. Set these to Place IDs, never universe IDs.
return table.freeze({
	Lobby = 95959589801712,
	Match = 136710165814639,
	Version = "Alderbank-Solo-1",
	Min = 2, Max = 5,
	Countdown = 15, LongWait = 90,
	HeartbeatTTL = 12, ReserveTTL = 20, ArrivalTTL = 90,
	Capacity = 80,
})
