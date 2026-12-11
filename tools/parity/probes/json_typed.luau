-- HttpService:JSONDecode of the typed objects JSONEncode writes for what JSON cannot hold ({"m":null,"t":"numeric","v":"inf"} for
-- the infinities and NaN, {"m":null,"t":"buffer","base64":"..."} for a buffer), alone, in an array and in an object: which keys
-- and values it takes for one, and what it gives for the rest (other "t" values, a missing or odd "v", "m" or "base64", extra
-- keys); and the round trips of those values.
local HttpService = game:GetService("HttpService")
local function Describe(Value, Depth)
	Depth = Depth or 0
	local Kind = typeof(Value)
	if Kind == "table" then
		if Depth > 4 then
			return "{...}"
		end
		local Keys = {}
		for Key, Item in Value do
			table.insert(Keys, tostring(Key) .. "=" .. Describe(Item, Depth + 1))
		end
		table.sort(Keys)
		return "{" .. table.concat(Keys, ",") .. "}"
	elseif Kind == "number" then
		-- (the bits too: which NaN)
		local High, Low = string.unpack("<I4", string.pack("<d", Value), 5), string.unpack("<I4", string.pack("<d", Value))
		return P.num(Value) .. string.format("/%08x%08x", High, Low)
	elseif Kind == "string" then
		return string.format("%q", Value)
	elseif Kind == "buffer" then
		return "buffer(" .. buffer.len(Value) .. ")" .. string.format("%q", buffer.tostring(Value))
	end
	return Kind .. ":" .. tostring(Value)
end
local function Decode(Text)
	return Describe(HttpService:JSONDecode(Text))
end

local Cases = {
	-- the numeric object
	'{"m":null,"t":"numeric","v":"inf"}',
	'{"m":null,"t":"numeric","v":"-inf"}',
	'{"m":null,"t":"numeric","v":"nan"}',
	'{"t":"numeric","v":"inf"}',
	'{"v":"-inf","t":"numeric","m":null}',
	'{"m":null,"t":"numeric","v":"inf","x":1}',
	'{"m":1,"t":"numeric","v":"inf"}',
	'{"m":"x","t":"numeric","v":"inf"}',
	'{"m":{},"t":"numeric","v":"inf"}',
	'{"t":"numeric","v":"inf","t":"numeric"}',
	'{"t":"numeric","v":"inf","v":"nan"}',
	'{"t":"numeric","v":"inf","t":"x"}',
	-- its "v"
	'{"t":"numeric","v":"INF"}',
	'{"t":"numeric","v":"Inf"}',
	'{"t":"numeric","v":"infinity"}',
	'{"t":"numeric","v":"Infinity"}',
	'{"t":"numeric","v":"+inf"}',
	'{"t":"numeric","v":"-nan"}',
	'{"t":"numeric","v":"NaN"}',
	'{"t":"numeric","v":"nan(ind)"}',
	'{"t":"numeric","v":" inf"}',
	'{"t":"numeric","v":"inf "}',
	'{"t":"numeric","v":"0"}',
	'{"t":"numeric","v":"-0"}',
	'{"t":"numeric","v":"1.5"}',
	'{"t":"numeric","v":"1e309"}',
	'{"t":"numeric","v":"0x10"}',
	'{"t":"numeric","v":""}',
	'{"t":"numeric","v":"abc"}',
	'{"t":"numeric","v":5}',
	'{"t":"numeric","v":-1.25}',
	'{"t":"numeric","v":null}',
	'{"t":"numeric","v":true}',
	'{"t":"numeric","v":[]}',
	'{"t":"numeric","v":{}}',
	'{"t":"numeric"}',
	'{"m":null,"t":"numeric"}',
	-- its "t"
	'{"t":"Numeric","v":"inf"}',
	'{"t":"NUMERIC","v":"inf"}',
	'{"t":"numeric ","v":"inf"}',
	'{"t":"number","v":"inf"}',
	'{"t":5,"v":"inf"}',
	'{"t":null,"v":"inf"}',
	'{"t":true,"v":"inf"}',
	'{"T":"numeric","v":"inf"}',
	'{"t":"numeric","V":"inf"}',
	-- the buffer object
	'{"m":null,"t":"buffer","base64":"AAEC/w=="}',
	'{"t":"buffer","base64":"AAEC/w=="}',
	'{"m":1,"t":"buffer","base64":"AAEC/w=="}',
	'{"t":"buffer","base64":"aGk="}',
	'{"t":"buffer","base64":"aGk"}',
	'{"t":"buffer","base64":""}',
	'{"t":"buffer","base64":"!!!!"}',
	'{"t":"buffer","base64":"a"}',
	'{"t":"buffer","base64":"aGk=aGk="}',
	'{"t":"buffer","base64":"aG k="}',
	'{"t":"buffer","base64":5}',
	'{"t":"buffer","base64":null}',
	'{"t":"buffer"}',
	'{"t":"buffer","v":"inf"}',
	'{"t":"buffer","base64":"aGk=","x":1}',
	'{"t":"numeric","v":"inf","base64":"aGk="}',
	'{"t":"Buffer","base64":"aGk="}',
	-- other "t" values
	'{"t":"","v":"inf"}',
	'{"t":"string","v":"inf"}',
	'{"t":"boolean","v":"true"}',
	'{"t":"nil"}',
	'{"t":"table","v":{}}',
	'{"t":"Vector3","v":"inf"}',
	'{"t":"vector","x":1,"y":2,"z":3}',
	'{"t":"Color3","r":1,"g":0,"b":0}',
	'{"t":"Instance","v":"inf"}',
	'{"t":"EnumItem","v":"inf"}',
	'{"t":"int64","v":"5"}',
	'{"t":"numeric2","v":"inf"}',
	'{"m":null}',
	'{"m":null,"v":"inf"}',
	'{"t":{"t":"numeric","v":"inf"}}',
	'{"v":{"t":"numeric","v":"inf"}}',
}
for _, Text in Cases do
	print(Text)
	print("  alone: " .. P.try(Decode, Text))
	print("  array: " .. P.try(Decode, "[1," .. Text .. ",2]"))
	print("  object: " .. P.try(Decode, '{"k":' .. Text .. "}"))
end

-- each object again marked as a typed one ("m":null first), and how the mark itself is read
for _, Text in Cases do
	if not string.find(Text, '"m"', 1, true) then
		local Marked = '{"m":null,' .. string.sub(Text, 2)
		print("marked " .. Marked .. ": " .. P.try(Decode, Marked))
	end
end
for _, Text in {
	'{"m":false,"t":"numeric","v":"inf"}',
	'{"m":[],"t":"numeric","v":"inf"}',
	'{"m":1,"m":null,"t":"numeric","v":"inf"}',
	'{"m":null,"m":1,"t":"numeric","v":"inf"}',
	'{"M":null,"t":"numeric","v":"inf"}',
	'{"m":null,"t":"numeric","v":{"m":null,"t":"numeric","v":"inf"}}',
	'{"m":null,"t":"buffer","base64":"aGk=","v":"inf"}',
	'{"m":null,"t":"numeric","v":"inf","base64":"aGk="}',
	'[{"m":null,"t":"numeric","v":"nan"},{"m":null}]',
	'{"a":{"m":null,"t":"numeric","v":"inf"},"b":{"m":null,"t":"x"}}',
} do
	print("mark " .. Text .. ": " .. P.try(Decode, Text))
end

-- round trips
for _, Case in { { "huge", math.huge }, { "-huge", -math.huge }, { "nan", 0 / 0 }, { "-nan", -(0 / 0) } } do
	print("encode " .. Case[1] .. ": " .. P.try(function()
		local Text = HttpService:JSONEncode({ Case[2], { k = Case[2] } })
		return Text, Decode(Text)
	end))
end
print("encode buffer: " .. P.try(function()
	local Text = HttpService:JSONEncode({ buffer.fromstring("hi\0\255") })
	return Text, Decode(Text)
end))
print("encode empty buffer: " .. P.try(function()
	local Text = HttpService:JSONEncode(buffer.create(0))
	return Text, Decode(Text)
end))
