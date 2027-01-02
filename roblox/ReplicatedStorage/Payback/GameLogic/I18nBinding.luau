--!strict
-- Payback Town I18nBinding - language binding for UI text
-- Pure Luau: no Roblox services. Testable in Lune.
--
-- Binds UI text elements to I18n keys, handling language switching
-- and key-to-text resolution with fallback.

local I18nBinding = {}
I18nBinding.__index = I18nBinding

export type Binding = {
	key: string,
	args: { unknown }?,
	element: any, -- UI element with a Text property
}

export type I18nBinding = {
	currentLanguage: string,
	bindings: { Binding },
	enDict: { [string]: string },
	esDict: { [string]: string },
}

-- Create a new I18nBinding.
function I18nBinding.new(enDict: { [string]: string }, esDict: { [string]: string }): I18nBinding
	local self = setmetatable({}, I18nBinding)
	self.currentLanguage = "EN"
	self.bindings = {}
	self.enDict = enDict
	self.esDict = esDict
	return self
end

-- Get the current language.
function I18nBinding:getLanguage(): string
	return self.currentLanguage
end

-- Set the current language. All bound elements are updated.
function I18nBinding:setLanguage(lang: string)
	if lang ~= "EN" and lang ~= "ES" then
		error("unsupported language: " .. tostring(lang))
	end
	self.currentLanguage = lang
	self:updateAll()
end

-- Resolve a key to text for the current language.
function I18nBinding:resolve(key: string, args: { unknown }?): string
	local dict = if self.currentLanguage == "EN" then self.enDict else self.esDict
	local value = dict[key]
	if value == nil then
		return key
	end
	if args then
		local result = value
		for i = 1, #args do
			result = string.gsub(result, "%%[sd]", tostring(args[i]), 1)
		end
		return result
	end
	return value
end

-- Bind a UI element to an I18n key. The element's Text property is updated.
function I18nBinding:bind(element: any, key: string, args: { unknown }?)
	table.insert(self.bindings, {
		key = key,
		args = args,
		element = element,
	})
	self:updateElement(element, key, args)
end

-- Update a specific bound element.
function I18nBinding:updateElement(element: any, key: string, args: { unknown }?)
	local text = self:resolve(key, args)
	if element and element.Text ~= nil then
		element.Text = text
	end
end

-- Update all bound elements.
function I18nBinding:updateAll()
	for _, binding in ipairs(self.bindings) do
		self:updateElement(binding.element, binding.key, binding.args)
	end
end

-- Get all bound keys.
function I18nBinding:getBoundKeys(): { string }
	local keys = {}
	for _, binding in ipairs(self.bindings) do
		table.insert(keys, binding.key)
	end
	return keys
end

return I18nBinding
