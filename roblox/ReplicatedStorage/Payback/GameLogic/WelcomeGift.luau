--!strict
-- Pure logic: welcome gift (+50 acorns, claimed once per player).
-- No Roblox services: deterministic and testable in Lune.
-- Source: Godot `claim_welcome_gift_if_needed`.

local WelcomeGift = {}

-- WELCOME_GIFT_COINS is the one-time welcome bonus paid to a new player.
local WELCOME_GIFT_COINS: number = 50

type Profile = {
	coins: number,
	welcomeGiftClaimed: boolean,
}

-- Grants the welcome gift exactly once. Returns the (possibly mutated)
-- profile and the number of coins granted (0 if already claimed).
function WelcomeGift.grant(profile: Profile): { profile: Profile, coinsGranted: number }
	if profile.welcomeGiftClaimed == true then
		return { profile = profile, coinsGranted = 0 }
	end

	profile.welcomeGiftClaimed = true
	profile.coins += WELCOME_GIFT_COINS

	return { profile = profile, coinsGranted = WELCOME_GIFT_COINS }
end

return WelcomeGift
