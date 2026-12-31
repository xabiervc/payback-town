--!strict
-- Pure Luau: decoration shop and unlock rules
-- No Roblox services. Reads decoration definitions from Config.

local DecorationShop = {}

type DecorationDef = {
	name: string,
	cost: number,
	rating: number,
	unlockRating: number,
}

type DecorationShopState = {
	owned: { number }, -- indices into DecorationDefs
	totalRating: number,
}

type DecorationResult = {
	success: boolean,
	newState: DecorationShopState,
	message: string,
}

function DecorationShop.new(definitions: { DecorationDef }): DecorationShopState
	return {
		owned = {},
		totalRating = 0,
	}
end

function DecorationShop.buy(
	defIndex: number,
	definitions: { DecorationDef },
	state: DecorationShopState
): DecorationResult
	local def = definitions[defIndex]
	if not def then
		return {
			success = false,
			newState = state,
			message = "Decoration not available.",
		}
	end

	if state.totalRating < def.unlockRating then
		return {
			success = false,
			newState = state,
			message = string.format("Locked until your Village Rating reaches %d.", def.unlockRating),
		}
	end

	if state.totalRating < def.cost then
		return {
			success = false,
			newState = state,
			message = "You need more acorns for that decoration.",
		}
	end

	local newOwned = { table.unpack(state.owned) }
	table.insert(newOwned, defIndex)
	local newState = {
		owned = newOwned,
		totalRating = state.totalRating + def.rating,
	}

	return {
		success = true,
		newState = newState,
		message = string.format("Placed %s in your hollow.", def.name),
	}
end

return DecorationShop
