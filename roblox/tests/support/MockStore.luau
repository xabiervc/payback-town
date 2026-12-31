--!strict
-- Shared mock in-memory store for Payback Town tests.
-- Single source of truth: this class must never be duplicated inside a test
-- file. Implements the store interface used by DataStoreManager and SessionLock.
-- No Roblox services: fully testable in Lune.

local MockStore = {}
MockStore.__index = MockStore

export type Store = {
	GetAsync: (store: Store, key: string) -> any?,
	SetAsync: (store: Store, key: string, value: any) -> boolean,
	UpdateAsync: (store: Store, key: string, updateFn: (any?) -> any?) -> any?,
	RemoveAsync: (store: Store, key: string) -> boolean,
}

function MockStore.new(): Store
	local self = setmetatable({}, MockStore)
	self._data = {}
	return self
end

function MockStore:GetAsync(key: string): any?
	return self._data[key]
end

function MockStore:SetAsync(key: string, value: any): boolean
	self._data[key] = value
	return true
end

function MockStore:UpdateAsync(key: string, updateFn: (any?) -> any?): any?
	local current = self._data[key]
	local newValue = updateFn(current)
	if newValue ~= nil then
		self._data[key] = newValue
	end
	return newValue
end

function MockStore:RemoveAsync(key: string): boolean
	self._data[key] = nil
	return true
end

return MockStore
