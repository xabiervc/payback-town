--!strict
-- Suite: WelcomeGift module tests (+50 acorns, once)
local WelcomeGift = require("../../ReplicatedStorage/Payback/GameLogic/WelcomeGift")

return function()
	local profile = { coins = 20, welcomeGiftClaimed = false }

	local result = WelcomeGift.grant(profile)
	assert(result.coinsGranted == 50, "welcome gift grants 50 acorns")
	assert(profile.coins == 70, "profile coins increased by 50")
	assert(profile.welcomeGiftClaimed == true, "welcome gift marked claimed")

	-- Second grant: idempotent, no extra coins
	local result2 = WelcomeGift.grant(profile)
	assert(result2.coinsGranted == 0, "second grant gives 0 coins")
	assert(profile.coins == 70, "profile coins unchanged on second grant")
	assert(profile.welcomeGiftClaimed == true, "still marked claimed")
end
