--!nocheck
-- Rust engine: what a server (`--run-context server`) has that a client does not, loaded after
-- services.luau (lua/stubs.rs) in a server run only: in-memory DataStoreService, MemoryStoreService
-- and MessagingService, Player:Kick, and the server side of remotes. A run's stores start empty and
-- live in its own VM, so no two runs share data.
--
-- Every async method makes a request (Asked): it yields one frame (task.wait) and then acts at once, reaching its store after
-- the yield, as Roblox's request reaches the service (a harness's Context.OnRequest can take longer or fail it), and an UpdateAsync
-- reads, transforms and writes in one step (its transform function runs once and cannot yield). Values are kept as copies of what
-- a data store can hold (JSON-like data and buffers), so a read never returns the table that was
-- written. Limits, error codes and the request budgets follow Roblox's data store, memory store and
-- MessagingService documentation; requests are never throttled, and the error texts are not measured
-- (docs/engine.md, "Server run context").

local R = ...
local Method = R.Method
local Create = R.Create
local RawSet = R.RawSet
local Missing = R.Missing
local Mute = R.Mute
local Pack, Unpack = table.pack, table.unpack

local Players = game:GetService("Players")

-- An error before the method yields names the script line that called it (the first frame that is not
-- the engine's), as the Rust behaviours' errors do; one after its yield has no position
local function Raise(Message)
	for Level = 2, 64 do
		local Source, Line = debug.info(Level, "sl")
		if Source == nil then
			break
		elseif Source ~= "[C]" and string.sub(Source, 1, 4) ~= "rur." then
			error(`{Source}:{Line}: {Message}`, 0)
		end
	end
	error(Message, 0)
end

-- (the checks below take At: true raises at the calling script's line, nil without a position)
local function Fail(Message, At)
	if At then
		Raise(Message)
	end
	error(Message, 0)
end

local At = true

-- A request a server's script makes of Roblox's services. A harness answers for them (Context.OnRequest): its handler is called with
-- the request on the thread that makes it, once the call's arguments are checked. How long it takes is how long the request takes
-- (it may yield), and a string it returns is the error the request fails with, raised without a position as Roblox raises one. The
-- request then takes its frame, as it does with no handler. A handler's own error is the harness's (an error in the Output) and fails
-- nothing.
local Handler, Registrar -- (Registrar: the Studio VM's thread that set it, lua/vms.rs; R.AnswerIn at the end)

R.OnRequest = function(Function)
	if Function ~= nil and type(Function) ~= "function" then
		error("Context.OnRequest: a function (or nil, for none) expected", 2)
	end
	Handler, Registrar = Function, R.StudioThread()
end

-- What the handler answers Request: nil, or the error it fails with
local function Answer(Request)
	local Ok, Failure if Registrar and not R.StudioThread() then Ok, Failure = R.AnswerIn(Registrar, Handler, Request) else Ok, Failure = xpcall(Handler, debug.traceback, Request) end
	if Ok and Failure ~= nil and type(Failure) ~= "string" then
		Ok, Failure = false, `Context.OnRequest: the handler returns nothing, or the error the request fails with (a string), not {typeof(Failure)}`
	end
	if Ok then
		return Failure
	end
	task.spawn(error, Failure, 0)
	return nil
end

local function NowMillis()
	return DateTime.now().UnixTimestampMillis
end

local function Now()
	return NowMillis() / 1000
end

-- A store's or a topic's request: Name, Key and Scope the store's (a thread that cannot yield is refused as the engine refuses it).
-- The seconds the handler took (0 without one): how much later than usual the request arrives
local function Asked(Service, Member, Name, Key, Scope)
	if not coroutine.isyieldable() then
		error("thread is not yieldable", 0)
	end
	local Failure, Took = nil, 0
	if Handler then
		local Started = Now()
		Failure = Answer({ Service = Service, Method = Member, Name = Name, Key = Key, Scope = Scope })
		Took = Now() - Started
	end
	task.wait()
	if Failure then
		error(Failure, 0)
	end
	return Took
end

local function StoreAsked(Store, Member, Key)
	Asked("DataStoreService", Member, Store.Name, Key, Store.Scope)
end

local function MemoryAsked(Structure, Member, Key)
	return Asked("MemoryStoreService", Member, Structure.Name, Key)
end

local function IsEnum(Value, EnumName)
	return typeof(Value) == "EnumItem" and Value.EnumType == Enum[EnumName]
end

-- Data a store holds: a copy of Value and its length as JSON, or nil and the kind that cannot be stored.
--
-- Roblox converts the value first, as BindableEvent:Fire copies a table (lua/bindable.rs): each table walked on the Lua
-- stack, a table inside an array one slot above its parent, one inside a dictionary two, so a table that would sit above
-- slot 300 raises "Max lua stack size reached" (before a cycle through it is found) and a table inside itself "tables cannot
-- be cyclic", both without a position and before anything that cannot be stored is looked for, wherever it is in the value.
-- Height is the slot the outermost table sits at, which each call has of its own: 1 for SetAsync and AddAsync (an array
-- nested 300 deep is stored, a dictionary 150), 6 for an UpdateAsync transform's result (295 and 148), 4 for PublishAsync
-- (297 and 149). Measured in a 0.747 playing server (tools/parity/probes/table_depth.luau); metadata's are not measured
-- (taken as SetAsync's and UpdateAsync's values').
--
-- The conversion writes a table out each time it appears, its time growing with what it writes (the same server: SetAsync
-- of one table of 1,000 numbers held 8,000 times took 0.4 s), and a cycle after all of it still raises first. Data counts the
-- value's JSON length as it walks and stops copying once that passes what the store takes (the value cannot be stored, but
-- the walk goes on for the errors that win over its size), and ree stops the walk past its own guard on a copy
-- (COPY_VALUES): the store then raises its size error, as a value of that many parts is larger than any store takes.

local function JsonStringLength(Text)
	local _, Escaped = string.gsub(Text, '[%c"\\]', "")
	return #Text + 2 + Escaped
end

local STACK_LIMIT = 300

-- ree's guard on a copy (lua/bindable.rs COPY_VALUES): the values Data and Converted walk at most in one value, each array
-- slot and dictionary entry counted, a table each time it appears
local COPY_VALUES = 4194304
local PAST_GUARD = `ree: this copy would make more than {COPY_VALUES} values (a table is copied once for each place it appears)`

-- The conversion's errors in a table at Height that Data stopped short of (it ends at the first thing it cannot store),
-- walked as the conversion walks it: an array to its border, anything else by its pairs. Walk: Ancestors (the tables it is
-- inside of) and Count (values walked: past COPY_VALUES it stops, no error found)
local Converted
local function ConvertedItem(Item, Height, Walk)
	Walk.Count += 1
	if type(Item) ~= "table" or Walk.Count > COPY_VALUES then
		return
	elseif Height > STACK_LIMIT then
		error("Max lua stack size reached", 0)
	elseif Walk.Ancestors[Item] then
		error("tables cannot be cyclic", 0)
	end
	Converted(Item, Height, Walk)
end
function Converted(Value, Height, Walk)
	Walk.Ancestors[Value] = true
	local Length = rawlen(Value)
	if Length > 0 then
		for Index = 1, Length do
			ConvertedItem(rawget(Value, Index), Height + 1, Walk)
			if Walk.Count > COPY_VALUES then
				return
			end
		end
	else
		for _, Item in next, Value do
			ConvertedItem(Item, Height + 2, Walk)
			if Walk.Count > COPY_VALUES then
				return
			end
		end
	end
	Walk.Ancestors[Value] = nil
end

-- The copy of Value (nil once the value is longer than State.Limit), or nil and the kind that cannot be stored. State: Seen
-- (the tables Data is inside of), Size (the value's JSON length so far: each part counted as the walk reaches it, a separator
-- before each entry but the first, so it only grows and ends at the whole length), Limit, Count (values walked) and Past (the
-- walk passed COPY_VALUES and stopped)
local function Data(Value, State, Height)
	local Walked = State.Count + 1
	State.Count = Walked
	if Walked > COPY_VALUES then
		State.Past = true
		return nil
	end
	local Kind = type(Value)
	if Kind == "nil" then
		State.Size += 4
		return nil
	elseif Kind == "boolean" then
		State.Size += if Value then 4 else 5
		return Value
	elseif Kind == "number" then
		State.Size += #tostring(Value)
		return Value
	elseif Kind == "string" then
		if utf8.len(Value) == nil then
			return nil, "string"
		end
		State.Size += JsonStringLength(Value)
		return Value
	elseif Kind == "buffer" then
		local Length = buffer.len(Value)
		State.Size += 36 + math.ceil(Length / 3) * 4
		if State.Size > State.Limit then
			return nil
		end
		local Copy = buffer.create(Length)
		buffer.copy(Copy, 0, Value)
		return Copy
	elseif Kind ~= "table" then
		return nil, typeof(Value)
	end
	local Seen = State.Seen
	if Height > STACK_LIMIT then
		error("Max lua stack size reached", 0)
	elseif Seen[Value] then
		error("tables cannot be cyclic", 0)
	end
	Seen[Value] = true
	local Count, Length = 0, rawlen(Value)
	for _ in next, Value do
		Count += 1
	end
	local IsArray = Count > 0 and Count == Length
	if IsArray then
		for Index = 1, Length do
			if rawget(Value, Index) == nil then
				IsArray = false
				break
			end
		end
	end
	State.Size += 2
	local Copy = if State.Size > State.Limit then nil else {}
	if IsArray then
		for Index = 1, Length do
			if Index > 1 then
				State.Size += 1
			end
			local Item, Bad = Data(rawget(Value, Index), State, Height + 1)
			if Bad or State.Past then
				return nil, Bad
			elseif Copy then
				if State.Size > State.Limit then
					Copy = nil
				else
					Copy[Index] = Item
				end
			end
		end
	else
		local First = true
		for Key, Item in next, Value do
			if type(Key) ~= "string" then
				return nil, if type(Key) == "number" then "Array" else "Dictionary"
			elseif utf8.len(Key) == nil then
				return nil, "string"
			end
			-- (the key, its colon, and a separator before each entry but the first)
			State.Size += JsonStringLength(Key) + if First then 1 else 2
			First = false
			local Copied, Bad = Data(Item, State, Height + 2)
			if Bad or State.Past then
				return nil, Bad
			elseif Copy then
				if State.Size > State.Limit then
					Copy = nil
				else
					Copy[Key] = Copied
				end
			end
		end
	end
	Seen[Value] = nil
	return Copy
end

-- Data of a value whose outermost table sits at Height, for a store that takes at most Limit bytes (nil: no limit), the
-- conversion's errors anywhere in it raised first: its copy (nil when longer than Limit), its JSON length (math.huge past
-- ree's guard, larger than any store takes) and the kind that cannot be stored
local function Stored(Value, Height, Limit)
	local State = { Seen = {}, Size = 0, Limit = Limit or math.huge, Count = 0, Past = false }
	local Copy, Bad = Data(Value, State, Height)
	if Bad and type(Value) == "table" then
		Converted(Value, Height, { Ancestors = {}, Count = 0 })
	end
	if State.Past then
		return nil, math.huge, nil
	end
	return Copy, State.Size, Bad
end

local function Clone(Value)
	if type(Value) == "table" then
		local Copy = {}
		for Key, Item in next, Value do
			Copy[Key] = Clone(Item)
		end
		return Copy
	elseif type(Value) == "buffer" then
		local Copy = buffer.create(buffer.len(Value))
		buffer.copy(Copy, 0, Value)
		return Copy
	end
	return Value
end

-- DataStoreService

local MAX_VALUE = 4194304
local MAX_METADATA = 300
local MAX_NAME = 50

local Handles = setmetatable({}, { __mode = "k" })
local Infos = setmetatable({}, { __mode = "k" })
local OptionMetadata = setmetatable({}, { __mode = "k" })
local Serial = 0

local function Storable(Value, At, Height)
	local Copy, Size, Bad = Stored(Value, Height, MAX_VALUE)
	if Bad then
		Fail(`104: Cannot store {Bad} in data store. Data stores can only accept valid UTF-8 characters.`, At)
	elseif Size > MAX_VALUE then
		Fail("105: Serialized value exceeds 4MB limit.", At)
	end
	return Copy
end

local function CheckKey(Key, At)
	if type(Key) == "number" then
		Key = tostring(Key)
	end
	if Key == nil then
		Fail("Argument 1 missing or nil", At)
	elseif type(Key) ~= "string" then
		Fail(`Unable to cast {typeof(Key)} to string`, At)
	elseif #Key == 0 then
		Fail("101: Key name can't be empty.", At)
	elseif #Key > MAX_NAME then
		Fail("102: Key name exceeds the 50 character limit.", At)
	end
	return Key
end

local function CheckUserIds(UserIds, At)
	if UserIds == nil then
		return {}
	end
	if type(UserIds) ~= "table" then
		Fail("513: Attribute userId format is invalid.", At)
	end
	local Copy = {}
	for Index, UserId in UserIds do
		if type(Index) ~= "number" or type(UserId) ~= "number" then
			Fail("513: Attribute userId format is invalid.", At)
		end
		Copy[Index] = UserId
	end
	return Copy
end

local function CheckMetadata(Metadata, At, Height)
	if Metadata == nil then
		return {}
	end
	if type(Metadata) ~= "table" then
		Fail("513: Attribute metadata format is invalid.", At)
	end
	local Copy, Size, Bad = Stored(Metadata, Height, MAX_METADATA)
	if Bad or (next(Metadata) ~= nil and #Metadata > 0) then
		Fail("513: Attribute metadata format is invalid.", At)
	elseif Size > MAX_METADATA then
		Fail("511: Metadata attribute size exceeds 300 limit.", At)
	end
	return Copy
end

local function Handle(Self, Member, At)
	local Store = Handles[Self]
	if not Store then
		Fail(`Expected ':' not '.' calling member function {Member}`, At)
	end
	return Store
end

-- The data of a store services.luau made (its constructors are a client's and a server's alike): its keys, and the time its first
-- and its last write came (ListDataStoresAsync)
local StoreList = {}
R.StoreMade = function(Instance_, Kind, Name, Scope)
	local Store = { Kind = Kind, Name = Name, Scope = Scope, Keys = {}, Instance = Instance_ }
	Handles[Instance_] = Store
	table.insert(StoreList, Store)
	-- (the client profile's data: SeedStore, at the end)
	if R.SeedStore then
		R.SeedStore(Store)
	end
end

-- (an options object's metadata casts as a client's does, services.luau: "Unable to cast double to Dictionary", "Argument 1 missing
-- or nil"; a server then holds it to the stores' metadata limit; SetExperimentalFeatures is services.luau's: measured, a 0.747 server,
-- tools/parity/probes/engine_data_methods.luau)
for _, Class in { "DataStoreSetOptions", "DataStoreIncrementOptions" } do
	Method(Class, "SetMetadata", function(Self, ...)
		local Attributes = R.CastAll({ { "Dictionary" } }, ...)
		OptionMetadata[Self] = CheckMetadata(Attributes, true, 1)
	end)
	Method(Class, "GetMetadata", function(Self)
		return Clone(OptionMetadata[Self] or {})
	end)
end

local function MetadataOf(Options)
	if typeof(Options) == "Instance" and OptionMetadata[Options] then
		return Clone(OptionMetadata[Options])
	end
	return {}
end

local function Current(Record)
	local Last = Record and Record.Versions[#Record.Versions]
	if Last and not Last.Deleted then
		return Last
	end
	return nil
end

local function KeyInfo(Record, Version)
	local Info = Create("DataStoreKeyInfo")
	RawSet(Info, "CreatedTime", Record.Created, true)
	RawSet(Info, "UpdatedTime", Version.Created, true)
	RawSet(Info, "Version", Version.Version, true)
	Infos[Info] = Version
	return Info
end
Method("DataStoreKeyInfo", "GetMetadata", function(Self)
	local Version = Infos[Self]
	return Clone(if Version then Version.Metadata else {})
end)
Method("DataStoreKeyInfo", "GetUserIds", function(Self)
	local Version = Infos[Self]
	return Clone(if Version then Version.UserIds else {})
end)

-- OnUpdate's events, by store and key
local UpdateEvents = setmetatable({}, { __mode = "k" })

local function Write(Store, Key, Value, UserIds, Metadata, Deleted)
	local Millis = NowMillis()
	Store.Created = Store.Created or Millis
	Store.Updated = Millis
	local Events = UpdateEvents[Store]
	if Events and Events[Key] and not Deleted then
		-- (the key's OnUpdate callbacks get the new value as deferred handlers: the engine's own dispatch, which no script pays for)
		Mute(true)
		Events[Key]:Fire(Clone(Value))
		Mute(false)
	end
	local Record = Store.Keys[Key]
	if not Record or (Store.Kind == "Ordered" and Deleted) then
		Record = { Created = Millis, Versions = {} }
		Store.Keys[Key] = Record
	end
	Serial += 1
	local Version = {
		Version = string.format("%016X.%010d.%016X.01", Millis, Serial, Millis),
		Created = Millis,
		Value = Value,
		UserIds = UserIds or {},
		Metadata = Metadata or {},
		Deleted = Deleted == true,
	}
	if Store.Kind == "Ordered" then
		Record.Versions = { Version }
	else
		table.insert(Record.Versions, Version)
	end
	return Record, Version
end

local function OrderedValue(Value, At)
	if type(Value) ~= "number" then
		Fail(`104: Cannot store {typeof(Value)} in data store. Data stores can only accept valid UTF-8 characters.`, At)
	elseif Value % 1 ~= 0 then
		Fail("104: Cannot store double in data store. Data stores can only accept valid UTF-8 characters.", At)
	end
end

-- The transform function's results; it runs on a thread of its own so that a yield is refused
local function Transform(Function, Member, ...)
	local Thread = coroutine.create(Function)
	local Results = Pack(coroutine.resume(Thread, ...))
	if not Results[1] then
		error(Results[2], 0)
	end
	if coroutine.status(Thread) ~= "dead" then
		task.cancel(Thread)
		error(`{Member}: the transform function cannot yield`, 0)
	end
	return Pack(Unpack(Results, 2, Results.n))
end

Method("GlobalDataStore", "GetAsync", function(Self, Key, _Options)
	local Store = Handle(Self, "GetAsync", At)
	Key = CheckKey(Key, At)
	StoreAsked(Store, "GetAsync", Key)
	local Record = Store.Keys[Key]
	local Version = Current(Record)
	if not Version then
		return nil
	elseif Store.Kind == "Ordered" then
		return Clone(Version.Value)
	end
	return Clone(Version.Value), KeyInfo(Record, Version)
end)

Method("GlobalDataStore", "SetAsync", function(Self, Key, Value, UserIds, Options)
	local Store = Handle(Self, "SetAsync", At)
	Key = CheckKey(Key, At)
	if Value == nil then
		Fail("Argument 2 missing or nil", At)
	end
	if Store.Kind == "Ordered" then
		OrderedValue(Value, At)
	end
	local Copy = Storable(Value, At, 1)
	UserIds = CheckUserIds(UserIds, At)
	local Metadata = MetadataOf(Options)
	StoreAsked(Store, "SetAsync", Key)
	local _, Version = Write(Store, Key, Copy, UserIds, Metadata)
	if Store.Kind ~= "Ordered" then
		return Version.Version
	end
	return nil
end)

Method("GlobalDataStore", "UpdateAsync", function(Self, Key, Function)
	local Store = Handle(Self, "UpdateAsync", At)
	Key = CheckKey(Key, At)
	if type(Function) ~= "function" then
		Fail(if Function == nil then "Argument 2 missing or nil" else "Unable to cast value to function", At)
	end
	StoreAsked(Store, "UpdateAsync", Key)
	local Ordered = Store.Kind == "Ordered"
	local Record = Store.Keys[Key]
	local Version = Current(Record)
	local Old = if Version then Clone(Version.Value) else nil
	local Results = Transform(Function, "UpdateAsync", Old, if Version and not Ordered then KeyInfo(Record, Version) else nil)
	if Results[1] == nil then
		return nil
	end
	if Ordered then
		OrderedValue(Results[1], nil)
	end
	local Copy = Storable(Results[1], nil, 6)
	local UserIds = CheckUserIds(Results[2], nil)
	local Metadata = CheckMetadata(Results[3], nil, 6)
	local Written, New = Write(Store, Key, Copy, UserIds, Metadata)
	if Ordered then
		return Clone(Copy)
	end
	return Clone(Copy), KeyInfo(Written, New)
end)

Method("GlobalDataStore", "IncrementAsync", function(Self, Key, Delta, UserIds, Options)
	local Store = Handle(Self, "IncrementAsync", At)
	Key = CheckKey(Key, At)
	if Delta == nil then
		Delta = 1
	elseif type(Delta) ~= "number" then
		Fail("Unable to cast value to int", At)
	end
	Delta = if Delta < 0 then math.ceil(Delta) else math.floor(Delta)
	UserIds = CheckUserIds(UserIds, At)
	local Metadata = MetadataOf(Options)
	StoreAsked(Store, "IncrementAsync", Key)
	local Version = Current(Store.Keys[Key])
	local Old = if Version then Version.Value else 0
	if type(Old) ~= "number" or Old % 1 ~= 0 then
		error("IncrementAsync: the stored value is not an integer", 0)
	end
	Write(Store, Key, Old + Delta, UserIds, Metadata)
	return Old + Delta
end)

Method("GlobalDataStore", "RemoveAsync", function(Self, Key)
	local Store = Handle(Self, "RemoveAsync", At)
	Key = CheckKey(Key, At)
	StoreAsked(Store, "RemoveAsync", Key)
	local Record = Store.Keys[Key]
	local Version = Current(Record)
	if not Version then
		return nil
	elseif Store.Kind == "Ordered" then
		Store.Keys[Key] = nil
		return Clone(Version.Value)
	end
	Write(Store, Key, nil, Version.UserIds, Version.Metadata, true)
	return Clone(Version.Value), KeyInfo(Record, Version)
end)

-- OnUpdate (deprecated; Roblox's documentation): the callback runs with the key's new value each time a SetAsync, an UpdateAsync or an
-- IncrementAsync of this server writes it (there is no other server to poll), as a deferred handler; the RBXScriptConnection it
-- returns disconnects it. The key is checked as GetAsync checks one; a callback that is no function raises as UpdateAsync's does.
Method("GlobalDataStore", "OnUpdate", function(Self, Key, Callback)
	local Store = Handle(Self, "OnUpdate", At)
	Key = CheckKey(Key, At)
	if type(Callback) ~= "function" then
		Fail(if Callback == nil then "Argument 2 missing or nil" else "Unable to cast value to function", At)
	end
	local Events = UpdateEvents[Store]
	if not Events then
		Events = {}
		UpdateEvents[Store] = Events
	end
	local Event = Events[Key]
	if not Event then
		Event = Create("BindableEvent")
		Events[Key] = Event
	end
	return Event.Event:Connect(Callback)
end)

-- BatchGetAsync (Roblox's documentation): an OrderedDataStore's values of 1 to 100 keys in one request, a dictionary of each key that
-- holds a value to `{ value = <its value> }`, the others left out; the options are unused. A standard or the global data store
-- raises; the texts of its errors are ree's own, the documentation gives none.
local BATCH_KEYS = 100
Method("GlobalDataStore", "BatchGetAsync", function(Self, Keys, _Options)
	local Store = Handle(Self, "BatchGetAsync", At)
	Keys = R.CastAll({ { "Array" } }, Keys)
	if Store.Kind ~= "Ordered" then
		Fail("BatchGetAsync is currently only supported on OrderedDataStore", At)
	elseif #Keys == 0 then
		Fail("BatchGetAsync: the keys array must contain at least one key", At)
	elseif #Keys > BATCH_KEYS then
		Fail(`BatchGetAsync: the keys array may contain at most {BATCH_KEYS} keys`, At)
	end
	local Checked = {}
	for Index, Key in Keys do
		Checked[Index] = CheckKey(Key, At)
	end
	StoreAsked(Store, "BatchGetAsync")
	local Found = {}
	for _, Key in Checked do
		local Version = Current(Store.Keys[Key])
		if Version then
			Found[Key] = { value = Clone(Version.Value) }
		end
	end
	return Found
end)

local function CheckVersion(Version, At)
	if type(Version) ~= "string" or not string.match(Version, "^%x+%.%d+%.%x+%.%d+$") then
		Fail("The version is not valid.", At)
	end
end

Method("DataStore", "GetVersionAsync", function(Self, Key, Version)
	local Store = Handle(Self, "GetVersionAsync", At)
	Key = CheckKey(Key, At)
	CheckVersion(Version, At)
	StoreAsked(Store, "GetVersionAsync", Key)
	local Record = Store.Keys[Key]
	for _, Entry in if Record then Record.Versions else {} do
		if Entry.Version == Version and not Entry.Deleted then
			return Clone(Entry.Value), KeyInfo(Record, Entry)
		end
	end
	return nil
end)

Method("DataStore", "GetVersionAtTimeAsync", function(Self, Key, Timestamp)
	local Store = Handle(Self, "GetVersionAtTimeAsync", At)
	Key = CheckKey(Key, At)
	if type(Timestamp) ~= "number" or Timestamp < 0 or Timestamp > NowMillis() + 600000 then
		Fail("Timestamp must be positive and not more than ten minutes in the future.", At)
	end
	StoreAsked(Store, "GetVersionAtTimeAsync", Key)
	local Record = Store.Keys[Key]
	local Found
	for _, Entry in if Record then Record.Versions else {} do
		if Entry.Created <= Timestamp then
			Found = Entry
		end
	end
	if not Found or Found.Deleted then
		return nil
	end
	return Clone(Found.Value), KeyInfo(Record, Found)
end)

Method("DataStore", "RemoveVersionAsync", function(Self, Key, Version)
	local Store = Handle(Self, "RemoveVersionAsync", At)
	Key = CheckKey(Key, At)
	CheckVersion(Version, At)
	StoreAsked(Store, "RemoveVersionAsync", Key)
	local Record = Store.Keys[Key]
	for Index, Entry in if Record then Record.Versions else {} do
		if Entry.Version == Version then
			table.remove(Record.Versions, Index)
			break
		end
	end
end)

-- Pages: the items cut into pages up front; IsFinished on the last. Advance: the request AdvanceToNextPageAsync makes
local PageLists = setmetatable({}, { __mode = "k" })

local function NewPages(Class, Items, PageSize, Advance, Cursor)
	local Pages = Create(Class)
	local List = {}
	for Index = 1, #Items, PageSize do
		table.insert(List, table.move(Items, Index, math.min(Index + PageSize - 1, #Items), 1, {}))
	end
	if #List == 0 then
		List[1] = {}
	end
	PageLists[Pages] = { List = List, Index = 1, Cursor = Cursor, Advance = Advance }
	RawSet(Pages, "IsFinished", #List <= 1, true)
	if Cursor then
		RawSet(Pages, "Cursor", Cursor(2, List) or "", true)
	end
	return Pages
end

local function PageCopy(Page)
	local Copy = {}
	for Index, Item in Page do
		Copy[Index] = if type(Item) == "table" then Clone(Item) else Item
	end
	return Copy
end

for _, Class in { "DataStorePages", "DataStoreVersionPages", "DataStoreKeyPages", "MemoryStoreHashMapPages", "DataStoreListingPages" } do
	Method(Class, "GetCurrentPage", function(Self)
		local Pages = PageLists[Self]
		return if Pages then PageCopy(Pages.List[Pages.Index]) else {}
	end)
	Method(Class, "AdvanceToNextPageAsync", function(Self)
		local Pages = PageLists[Self]
		if not Pages or Pages.Index >= #Pages.List then
			Raise("No pages to advance to.")
		end
		Pages.Advance("AdvanceToNextPageAsync")
		Pages.Index += 1
		RawSet(Self, "IsFinished", Pages.Index >= #Pages.List, true)
		if Pages.Cursor then
			RawSet(Self, "Cursor", Pages.Cursor(Pages.Index + 1, Pages.List) or "", true)
		end
	end)
end

local function PageSize(Size, Default, Maximum)
	if type(Size) ~= "number" or Size <= 0 then
		return Default
	end
	return math.min(math.floor(Size), Maximum)
end

Method("DataStore", "ListVersionsAsync", function(Self, Key, Direction, MinDate, MaxDate, Size)
	local Store = Handle(Self, "ListVersionsAsync", At)
	Key = CheckKey(Key, At)
	if Direction ~= nil and not IsEnum(Direction, "SortDirection") then
		Fail("Unable to cast value to Enum.SortDirection", At)
	end
	StoreAsked(Store, "ListVersionsAsync", Key)
	local Items = {}
	local Record = Store.Keys[Key]
	for _, Entry in if Record then Record.Versions else {} do
		local After = type(MinDate) ~= "number" or MinDate <= 0 or Entry.Created >= MinDate
		local Before = type(MaxDate) ~= "number" or MaxDate <= 0 or Entry.Created <= MaxDate
		if After and Before then
			local Info = Create("DataStoreObjectVersionInfo")
			RawSet(Info, "CreatedTime", Entry.Created, true)
			RawSet(Info, "IsDeleted", Entry.Deleted, true)
			RawSet(Info, "Version", Entry.Version, true)
			table.insert(Items, Info)
		end
	end
	if Direction == Enum.SortDirection.Descending then
		local Reversed = {}
		for Index = #Items, 1, -1 do
			table.insert(Reversed, Items[Index])
		end
		Items = Reversed
	end
	return NewPages("DataStoreVersionPages", Items, PageSize(Size, 1024, 1024), function(Member)
		StoreAsked(Store, Member, Key)
	end)
end)

Method("DataStore", "ListKeysAsync", function(Self, Prefix, Size, Cursor, ExcludeDeleted)
	local Store = Handle(Self, "ListKeysAsync", At)
	Prefix = if Prefix == nil then "" else tostring(Prefix)
	Cursor = if type(Cursor) == "string" then Cursor else ""
	StoreAsked(Store, "ListKeysAsync")
	local Names = {}
	for Name, Record in Store.Keys do
		local Deleted = Current(Record) == nil
		if string.sub(Name, 1, #Prefix) == Prefix and Name >= Cursor and not (Deleted and ExcludeDeleted) then
			table.insert(Names, Name)
		end
	end
	table.sort(Names)
	local Items = {}
	for _, Name in Names do
		local Entry = Create("DataStoreKey")
		RawSet(Entry, "KeyName", Name, true)
		table.insert(Items, Entry)
	end
	return NewPages("DataStoreKeyPages", Items, PageSize(Size, 50, 1024), function(Member)
		StoreAsked(Store, Member)
	end, function(Index, List)
		local Page = List[Index]
		return Page and Page[1] and Page[1].KeyName
	end)
end)

-- ListDataStoresAsync (Roblox's documentation): the experience's data stores that hold a key, by name (a name's scopes once), whose
-- name starts with the prefix, from the cursor on, 32 a page when the page size is 0 (no largest size is documented): a
-- DataStoreListingPages of DataStoreInfo (DataStoreName, CreatedTime and UpdatedTime: its first and its last write, in milliseconds),
-- its Cursor the next page's first name. The arguments cast as a client's methods cast them.
Method("DataStoreService", "ListDataStoresAsync", function(_, ...)
	local Prefix, Size, Cursor = R.CastAll({ { "string", "" }, { "int", 0 }, { "string", "" } }, ...)
	Asked("DataStoreService", "ListDataStoresAsync")
	local Named = {}
	for _, Store in StoreList do
		local Holds = false
		for _, Record in Store.Keys do
			if Current(Record) then
				Holds = true
				break
			end
		end
		if Store.Kind == "Standard" and Holds and string.sub(Store.Name, 1, #Prefix) == Prefix and Store.Name >= Cursor then
			local Entry = Named[Store.Name]
			if not Entry then
				Named[Store.Name] = { Created = Store.Created, Updated = Store.Updated }
			else
				Entry.Created = math.min(Entry.Created, Store.Created)
				Entry.Updated = math.max(Entry.Updated, Store.Updated)
			end
		end
	end
	local Names = {}
	for Name in Named do
		table.insert(Names, Name)
	end
	table.sort(Names)
	local Items = {}
	for _, Name in Names do
		local Info = Create("DataStoreInfo")
		RawSet(Info, "DataStoreName", Name, true)
		RawSet(Info, "CreatedTime", Named[Name].Created, true)
		RawSet(Info, "UpdatedTime", Named[Name].Updated, true)
		table.insert(Items, Info)
	end
	return NewPages("DataStoreListingPages", Items, if Size > 0 then Size else 32, function(Member)
		Asked("DataStoreService", Member)
	end, function(Index, List)
		local Page = List[Index]
		return Page and Page[1] and Page[1].DataStoreName
	end)
end)

Method("OrderedDataStore", "GetSortedAsync", function(Self, Ascending, Size, MinValue, MaxValue)
	local Store = Handle(Self, "GetSortedAsync", At)
	if type(Size) ~= "number" or Size < 1 or Size > 100 then
		Fail("106: PageSize must be within a predefined range.", At)
	elseif MinValue ~= nil and (type(MinValue) ~= "number" or MinValue % 1 ~= 0) then
		Fail("106: MinValue must be an integer.", At)
	elseif MaxValue ~= nil and (type(MaxValue) ~= "number" or MaxValue % 1 ~= 0) then
		Fail("106: MaxValue must be an integer.", At)
	elseif MinValue ~= nil and MaxValue ~= nil and MaxValue < MinValue then
		Fail("107: MaxValue must be greater than or equal to MinValue.", At)
	end
	StoreAsked(Store, "GetSortedAsync")
	local Items = {}
	for Key, Record in Store.Keys do
		local Version = Current(Record)
		if Version and (MinValue == nil or Version.Value >= MinValue) and (MaxValue == nil or Version.Value <= MaxValue) then
			table.insert(Items, { key = Key, value = Version.Value })
		end
	end
	table.sort(Items, function(A, B)
		if A.value ~= B.value then
			return if Ascending then A.value < B.value else A.value > B.value
		end
		return A.key < B.key
	end)
	return NewPages("DataStorePages", Items, math.floor(Size), function(Member)
		StoreAsked(Store, Member)
	end)
end)

-- MemoryStoreService: sorted maps, hash maps and queues by name; items expire on the run's clock

local MAX_EXPIRATION = 3888000
local MAX_ITEM = 32 * 1024
local MemoryStores = { SortedMap = {}, HashMap = {}, Queue = {} }
local MemoryHandles = setmetatable({}, { __mode = "k" })

local function MemoryFail(Code, Message, At)
	Fail(`Code: {Code}, Error: {Message}`, At)
end

local function MemoryKey(Key, At)
	if type(Key) ~= "string" or #Key == 0 or #Key > 128 then
		MemoryFail("InvalidRequest", "The key must be a string of 1 to 128 characters.", At)
	end
	return Key
end

local function MemoryValue(Value, At, Height)
	local Copy, Size, Bad = Stored(Value, Height, MAX_ITEM)
	if Bad or Value == nil then
		MemoryFail("InvalidRequest", "Unable to convert value to json.", At)
	elseif Size > MAX_ITEM then
		MemoryFail("ItemValueSizeTooLarge", "Value size exceeds limit (32 KB).", At)
	end
	return Copy
end

local function Expiration(Seconds, At)
	if type(Seconds) ~= "number" or Seconds < 0 or Seconds > MAX_EXPIRATION then
		MemoryFail("InvalidExpirationTime", "The field 'expiration' time must be between 0 and 3,888,000.", At)
	end
	return Now() + Seconds
end

local function SortKey(Key, At)
	if Key ~= nil and type(Key) ~= "number" and type(Key) ~= "string" then
		MemoryFail("InvalidRequest", "Unable to convert sortKey to a valid number or string.", At)
	end
	return Key
end

local function Count(Value, At)
	if type(Value) ~= "number" or Value < 1 or Value > 200 or Value % 1 ~= 0 then
		MemoryFail("InvalidRequest", "The count must be an integer from 1 to 200.", At)
	end
	return Value
end

local function Live(Items, Key)
	local Item = Items[Key]
	if Item and Item.Expires <= Now() then
		Items[Key] = nil
		return nil
	end
	return Item
end

-- A structure by its name, which takes any value as its text, as a data store's name does (services.luau StoreText): one instance a
-- name (a queue's a name and invisibility timeout), a child of MemoryStoreService named "Instance" (measured, a 0.747 server:
-- tools/parity/probes/stores_sync.luau)
local MemoryInstances = {}
local function Memory(Kind, Class, Name, At, Extra)
	Name = R.StoreText(Name, 1)
	local Structure = MemoryStores[Kind][Name]
	if not Structure then
		Structure = { Name = Name, Items = {}, Serial = 0, Reads = {} }
		MemoryStores[Kind][Name] = Structure
		-- (and here: SeedMemory)
		if R.SeedMemory then
			R.SeedMemory(Kind, Name, Structure)
		end
	end
	local Id = `{Kind}\0{Name}\0{Extra}`
	local Instance_ = MemoryInstances[Id]
	if not Instance_ then
		Instance_ = Create(Class)
		RawSet(Instance_, "Name", "Instance", true)
		R.SetParent(Instance_, game:GetService("MemoryStoreService"))
		MemoryInstances[Id] = Instance_
		MemoryHandles[Instance_] = { Structure = Structure, Extra = Extra }
	end
	return Instance_
end

local function MemoryHandle(Self, Member, At)
	local Found = MemoryHandles[Self]
	if not Found then
		Fail(`Expected ':' not '.' calling member function {Member}`, At)
	end
	return Found.Structure, Found.Extra
end

Method("MemoryStoreService", "GetSortedMap", function(_, Name)
	return Memory("SortedMap", "MemoryStoreSortedMap", Name, true)
end)
Method("MemoryStoreService", "GetHashMap", function(_, Name)
	return Memory("HashMap", "MemoryStoreHashMap", Name, true)
end)
Method("MemoryStoreService", "GetQueue", function(_, Name, ...)
	local Timeout = R.CastAll({ { "int", 30 } }, ...)
	return Memory("Queue", "MemoryStoreQueue", Name, true, Timeout)
end)

-- Sorted map order (Roblox's documentation): numeric sort keys, then string sort keys, then items without
-- one; equal sort keys by key. A bound without a key sorts before (lower) or after (upper) every key of its
-- sort key, and one without a sort key stands among the items that have none.
local function Rank(Sort)
	return if type(Sort) == "number" then 0 elseif type(Sort) == "string" then 1 else 2
end

local function Compare(SortA, KeyA, SortB, KeyB)
	local RankA, RankB = Rank(SortA), Rank(SortB)
	if RankA ~= RankB then
		return if RankA < RankB then -1 else 1
	elseif RankA < 2 and SortA ~= SortB then
		return if SortA < SortB then -1 else 1
	elseif KeyA == KeyB then
		return 0
	end
	return if KeyA < KeyB then -1 else 1
end

local function Bound(Value, Upper, At)
	if Value == nil then
		return nil
	elseif type(Value) ~= "table" or (Value.key ~= nil and type(Value.key) ~= "string") then
		MemoryFail("InvalidRequest", "A bound must be a table with a key and/or sortKey.", At)
	end
	SortKey(Value.sortKey, At)
	return { Sort = Value.sortKey, Key = if Value.key ~= nil then Value.key elseif Upper then false else nil }
end

local function OrderOf(Item, Key, Bound_)
	local KeyB = Bound_.Key
	if KeyB == nil or KeyB == false then
		local Order = Compare(Item.Sort, Key, Bound_.Sort, Key)
		if Order ~= 0 then
			return Order
		end
		return if KeyB == false then -1 else 1
	end
	return Compare(Item.Sort, Key, Bound_.Sort, KeyB)
end

Method("MemoryStoreSortedMap", "SetAsync", function(Self, Key, Value, Seconds, Sort)
	local Map = MemoryHandle(Self, "SetAsync", At)
	Key = MemoryKey(Key, At)
	local Copy = MemoryValue(Value, At, 1)
	local Expires = Expiration(Seconds, At)
	Sort = SortKey(Sort, At)
	Expires += MemoryAsked(Map, "SetAsync", Key)
	local Existed = Live(Map.Items, Key) ~= nil
	Map.Items[Key] = { Value = Copy, Sort = Sort, Expires = Expires }
	return Existed
end)
Method("MemoryStoreSortedMap", "GetAsync", function(Self, Key)
	local Map = MemoryHandle(Self, "GetAsync", At)
	Key = MemoryKey(Key, At)
	MemoryAsked(Map, "GetAsync", Key)
	local Item = Live(Map.Items, Key)
	if not Item then
		return nil
	end
	return Clone(Item.Value), Item.Sort
end)
Method("MemoryStoreSortedMap", "RemoveAsync", function(Self, Key)
	local Map = MemoryHandle(Self, "RemoveAsync", At)
	Key = MemoryKey(Key, At)
	MemoryAsked(Map, "RemoveAsync", Key)
	Map.Items[Key] = nil
end)
Method("MemoryStoreSortedMap", "UpdateAsync", function(Self, Key, Function, Seconds)
	local Map = MemoryHandle(Self, "UpdateAsync", At)
	Key = MemoryKey(Key, At)
	if type(Function) ~= "function" then
		Fail("Argument 2 missing or nil", At)
	end
	local Expires = Expiration(Seconds, At)
	Expires += MemoryAsked(Map, "UpdateAsync", Key)
	local Item = Live(Map.Items, Key)
	local Results = Transform(Function, "UpdateAsync", if Item then Clone(Item.Value) else nil, if Item then Item.Sort else nil)
	if Results[1] == nil then
		return nil
	end
	local Copy = MemoryValue(Results[1], nil, 6)
	local Sort = SortKey(Results[2], nil)
	Map.Items[Key] = { Value = Copy, Sort = Sort, Expires = Expires }
	return Clone(Copy), Sort
end)
Method("MemoryStoreSortedMap", "GetRangeAsync", function(Self, Direction, Limit, Lower, Upper)
	local Map = MemoryHandle(Self, "GetRangeAsync", At)
	if not IsEnum(Direction, "SortDirection") then
		Fail(if Direction == nil then "Argument 1 missing or nil" else "Unable to cast value to Enum.SortDirection", At)
	end
	Limit = Count(Limit, At)
	Lower = Bound(Lower, false, At)
	Upper = Bound(Upper, true, At)
	MemoryAsked(Map, "GetRangeAsync")
	local Keys = {}
	for Key in Map.Items do
		local Item = Live(Map.Items, Key)
		if Item and (not Lower or OrderOf(Item, Key, Lower) > 0) and (not Upper or OrderOf(Item, Key, Upper) < 0) then
			table.insert(Keys, Key)
		end
	end
	table.sort(Keys, function(A, B)
		return Compare(Map.Items[A].Sort, A, Map.Items[B].Sort, B) < 0
	end)
	local Items = {}
	local Descending = Direction == Enum.SortDirection.Descending
	for Index = 1, math.min(Limit, #Keys) do
		local Key = Keys[if Descending then #Keys + 1 - Index else Index]
		local Item = Map.Items[Key]
		table.insert(Items, { key = Key, value = Clone(Item.Value), sortKey = Item.Sort })
	end
	return Items
end)
Method("MemoryStoreSortedMap", "GetSizeAsync", function(Self)
	local Map = MemoryHandle(Self, "GetSizeAsync", true)
	MemoryAsked(Map, "GetSizeAsync")
	local Size = 0
	for Key in Map.Items do
		if Live(Map.Items, Key) then
			Size += 1
		end
	end
	return Size
end)

Method("MemoryStoreHashMap", "SetAsync", function(Self, Key, Value, Seconds)
	local Map = MemoryHandle(Self, "SetAsync", At)
	Key = MemoryKey(Key, At)
	local Copy = MemoryValue(Value, At, 1)
	local Expires = Expiration(Seconds, At)
	Expires += MemoryAsked(Map, "SetAsync", Key)
	Map.Items[Key] = { Value = Copy, Expires = Expires }
	return true
end)
Method("MemoryStoreHashMap", "GetAsync", function(Self, Key)
	local Map = MemoryHandle(Self, "GetAsync", At)
	Key = MemoryKey(Key, At)
	MemoryAsked(Map, "GetAsync", Key)
	local Item = Live(Map.Items, Key)
	return if Item then Clone(Item.Value) else nil
end)
Method("MemoryStoreHashMap", "RemoveAsync", function(Self, Key)
	local Map = MemoryHandle(Self, "RemoveAsync", At)
	Key = MemoryKey(Key, At)
	MemoryAsked(Map, "RemoveAsync", Key)
	Map.Items[Key] = nil
end)
Method("MemoryStoreHashMap", "UpdateAsync", function(Self, Key, Function, Seconds)
	local Map = MemoryHandle(Self, "UpdateAsync", At)
	Key = MemoryKey(Key, At)
	if type(Function) ~= "function" then
		Fail("Argument 2 missing or nil", At)
	end
	local Expires = Expiration(Seconds, At)
	Expires += MemoryAsked(Map, "UpdateAsync", Key)
	local Item = Live(Map.Items, Key)
	local Results = Transform(Function, "UpdateAsync", if Item then Clone(Item.Value) else nil)
	if Results[1] == nil then
		return nil
	end
	local Copy = MemoryValue(Results[1], nil, 6)
	Map.Items[Key] = { Value = Copy, Expires = Expires }
	return Clone(Copy)
end)
Method("MemoryStoreHashMap", "ListItemsAsync", function(Self, Limit)
	local Map = MemoryHandle(Self, "ListItemsAsync", At)
	Limit = Count(Limit, At)
	MemoryAsked(Map, "ListItemsAsync")
	local Keys = {}
	for Key in Map.Items do
		if Live(Map.Items, Key) then
			table.insert(Keys, Key)
		end
	end
	table.sort(Keys)
	local Items = {}
	for _, Key in Keys do
		table.insert(Items, { key = Key, value = Clone(Map.Items[Key].Value) })
	end
	return NewPages("MemoryStoreHashMapPages", Items, Limit, function(Member)
		MemoryAsked(Map, Member)
	end)
end)

-- Queues: higher priority first, then in the order added; a read hides its items for the queue's
-- invisibility timeout until RemoveAsync takes them; ReadAsync tries again every 2 s while it waits
local function Visible(Queue, Now_)
	local Found = {}
	for Index = #Queue.Items, 1, -1 do
		if Queue.Items[Index].Expires <= Now_ then
			table.remove(Queue.Items, Index)
		end
	end
	for _, Item in Queue.Items do
		if Item.Hidden <= Now_ then
			table.insert(Found, Item)
		end
	end
	table.sort(Found, function(A, B)
		if A.Priority ~= B.Priority then
			return A.Priority > B.Priority
		end
		return A.Serial < B.Serial
	end)
	return Found
end

Method("MemoryStoreQueue", "AddAsync", function(Self, Value, Seconds, Priority)
	local Queue = MemoryHandle(Self, "AddAsync", At)
	local Copy = MemoryValue(Value, At, 1)
	local Expires = Expiration(Seconds, At)
	if Priority ~= nil and type(Priority) ~= "number" then
		Fail("Unable to cast value to double", At)
	end
	Expires += MemoryAsked(Queue, "AddAsync")
	Queue.Serial += 1
	table.insert(Queue.Items, { Value = Copy, Expires = Expires, Priority = Priority or 0, Serial = Queue.Serial, Hidden = 0 })
end)
Method("MemoryStoreQueue", "ReadAsync", function(Self, Limit, AllOrNothing, WaitTimeout)
	local Queue, Invisibility = MemoryHandle(Self, "ReadAsync", At)
	Limit = Count(Limit, At)
	WaitTimeout = if type(WaitTimeout) == "number" then WaitTimeout else -1
	local Started = Now()
	MemoryAsked(Queue, "ReadAsync")
	while true do
		local Found = Visible(Queue, Now())
		if #Found >= Limit or (#Found > 0 and not AllOrNothing) then
			local Values, Taken = {}, {}
			for Index = 1, math.min(Limit, #Found) do
				local Item = Found[Index]
				Item.Hidden = Now() + Invisibility
				table.insert(Taken, Item)
				table.insert(Values, Clone(Item.Value))
			end
			Queue.Serial += 1
			local Id = string.format("%016X", Queue.Serial)
			Queue.Reads[Id] = Taken
			return Values, Id
		elseif WaitTimeout >= 0 and Now() - Started >= WaitTimeout then
			return {}, nil
		end
		task.wait(if WaitTimeout >= 0 then math.min(2, math.max(WaitTimeout - (Now() - Started), 0)) else 2)
	end
end)
Method("MemoryStoreQueue", "RemoveAsync", function(Self, Id)
	local Queue = MemoryHandle(Self, "RemoveAsync", At)
	if type(Id) ~= "string" then
		Fail("Argument 1 missing or nil", At)
	end
	MemoryAsked(Queue, "RemoveAsync")
	local Taken = Queue.Reads[Id]
	Queue.Reads[Id] = nil
	for _, Item in Taken or {} do
		local Index = table.find(Queue.Items, Item)
		if Index then
			table.remove(Queue.Items, Index)
		end
	end
end)
Method("MemoryStoreQueue", "GetSizeAsync", function(Self, ExcludeInvisible)
	local Queue = MemoryHandle(Self, "GetSizeAsync", true)
	MemoryAsked(Queue, "GetSizeAsync")
	local Now_ = Now()
	local Visible_ = Visible(Queue, Now_)
	return if ExcludeInvisible then #Visible_ else #Queue.Items
end)

-- MessagingService: a topic is a BindableEvent of its own; PublishAsync delivers a copy of the message
-- ({Data, Sent}) to this server's subscribers (the only server there is) a frame after it is called

local Topics = {}
-- (a message of at most 1 kB: Roblox's documentation)
local MAX_MESSAGE = 1024

local function Topic(Name, At)
	if type(Name) ~= "string" then
		Fail(if Name == nil then "Argument 1 missing or nil" else `Unable to cast {typeof(Name)} to string`, At)
	elseif #Name == 0 or #Name > 80 then
		Fail("The topic name must be 1 to 80 characters long.", At)
	end
	return Name
end

Method("MessagingService", "SubscribeAsync", function(_, Name, Callback)
	Name = Topic(Name, At)
	if type(Callback) ~= "function" then
		Fail("Argument 2 missing or nil", At)
	end
	Asked("MessagingService", "SubscribeAsync", Name)
	local Event = Topics[Name]
	if not Event then
		Event = Create("BindableEvent")
		Topics[Name] = Event
	end
	return Event.Event:Connect(Callback)
end)
Method("MessagingService", "PublishAsync", function(_, Name, Message)
	Name = Topic(Name, At)
	local Copy, Size, Bad = Stored(Message, 4, MAX_MESSAGE)
	if Bad then
		Fail(`PublishAsync: cannot send {Bad}`, At)
	elseif Size > MAX_MESSAGE then
		Fail("PublishAsync: the message is larger than 1 kB", At)
	end
	Asked("MessagingService", "PublishAsync", Name)
	local Event = Topics[Name]
	if Event then
		Event:Fire({ Data = Copy, Sent = Now() })
	end
end)

-- TeleportService, the server's side: TeleportAsync, ReserveServer and ReserveServerAsync, the arguments cast as services.luau casts
-- them. The checks, the refusals and what a failed request does are measured in a 0.747 playing server whose session reaches no
-- network (tools/parity/probes/teleport_calls.luau, teleport_requests.luau, loopback/teleport_failed.luau); a request that succeeds
-- is never seen there, so its answers are Roblox's documentation's.
--
-- TeleportAsync checks its options ("Can only specify one of ..."), the place ("Invalid placeId."), the list ("Invalid list of players
-- for teleport." when empty, "Invalid player for teleport. The invalid instance name is Folder." for its first instance that is no
-- Player, then a nil in it). Each player may be asked for five times, a request counting once for each time the list names the
-- player, the count starting over five seconds after the last answer; a list whose every player has used them up, or has a request
-- under way, raises "All players in teleport request are already in progress or throttled.", and any other list is asked for whole.
-- A request that fails raises its error when it comes back; when the options name a reserved server by its access code or id, each
-- listed player still in the game fires OnTeleport (Failed, the place, "") first, on its client too, and TeleportService fires
-- TeleportInitFailed (Failure, the error, the place, the options themselves). A thread that cannot yield raises "thread is not
-- yieldable", its request made all the same. With no handler to answer it (Context.OnRequest) a call reports itself not emulated once
-- its arguments are checked.
--
-- A request that succeeds returns a TeleportAsyncResult when the options name a private server (its PrivateServerId, and its access
-- code for an access code or a new reserved server), else nothing; the players stay until the harness lets them go (Context.Leave).

local TELEPORT_REQUESTS = 5
local TELEPORT_REQUESTS_RESET = 5
local TeleportCounts = setmetatable({}, { __mode = "k" })
local ReservedServers, ReservedCount = {}, 0

-- A new reserved server's access code and private server id (opaque to a script; the run's own, counted)
local function NewReservedServer()
	ReservedCount += 1
	local Code, Id = `reserved-server-{ReservedCount}`, string.format("00000000-0000-4000-8000-%012x", ReservedCount)
	ReservedServers[Code] = Id
	return Code, Id
end

local function TeleportRefused(Text)
	R.Charge(R.Cost.TeleportRefusedServer)
	error(Text, 0)
end

-- The options' private server fields that are set, by name
local PRIVATE_SERVER_FIELDS = { "ReservedServerId", "VipServerId", "ReservedServerAccessCode", "ServerInstanceId" }
local function Destination(Options)
	if typeof(Options) ~= "Instance" or not Options:IsA("TeleportOptions") then
		return {}, 0
	end
	local Set, Count = {}, 0
	for _, Field in PRIVATE_SERVER_FIELDS do
		local Value = R.RawGet(Options, Field)
		if Value ~= "" then
			Set[Field] = Value
			Count += 1
		end
	end
	if R.RawGet(Options, "ShouldReserveServer") then
		Set.ShouldReserveServer = true
		Count += 1
	end
	return Set, Count
end

local function TeleportResult(Set)
	local Id, Code = Set.ReservedServerId or Set.VipServerId, Set.ReservedServerAccessCode
	if Code then
		Id = ReservedServers[Code]
		if not Id then
			ReservedCount += 1
			Id = string.format("00000000-0000-4000-8000-%012x", ReservedCount)
			ReservedServers[Code] = Id
		end
	elseif Set.ShouldReserveServer then
		Code, Id = NewReservedServer()
	end
	if not Id then
		return nil
	end
	local Result = Create("TeleportAsyncResult")
	RawSet(Result, "PrivateServerId", Id, true)
	RawSet(Result, "ReservedServerAccessCode", Code or "", true)
	return Result
end

-- Whether a request of a player is under way (one whose caller was cancelled is over: it never comes back)
local function UnderWay(Asks)
	for Thread in Asks.Pending do
		if coroutine.status(Thread) ~= "dead" then
			return true
		end
		Asks.Pending[Thread] = nil
		Asks.Ended = Now()
	end
	return false
end

-- The request of a checked call: what comes back
local function Teleported(Self, PlaceId, List, Options, Set)
	local Caller = coroutine.running()
	for _, Player in List do
		TeleportCounts[Player].Count += 1
		TeleportCounts[Player].Pending[Caller] = true
	end
	local Failure = Answer({ Service = "TeleportService", Method = "TeleportAsync", PlaceId = PlaceId, Players = table.clone(List), Options = Options })
	task.wait()
	for _, Player in List do
		TeleportCounts[Player].Pending[Caller] = nil
		TeleportCounts[Player].Ended = Now()
	end
	if not Failure then
		return TeleportResult(Set)
	end
	if Set.ReservedServerAccessCode or Set.ReservedServerId then
		for _, Player in List do
			if Player.Parent == Players then
				R.FireEvent(Player, "OnTeleport", Enum.TeleportState.Failed, PlaceId, "")
				R.FireOnClient(Player, "OnTeleport", Enum.TeleportState.Failed, PlaceId, "")
				R.FireEvent(Self, "TeleportInitFailed", Player, Enum.TeleportResult.Failure, Failure, PlaceId, Options)
			end
		end
	end
	error(Failure, 0)
end

Method("TeleportService", "TeleportAsync", function(Self, ...)
	local PlaceId, Given, Options = R.TeleportArguments(...)
	local Set, Count = Destination(Options)
	if Count > 1 then
		TeleportRefused("Can only specify one of ReservedServerId, VipServerId, ReservedServerAccessCode, ShouldReserveServer, or ServerInstanceId.")
	elseif PlaceId <= 0 then
		TeleportRefused("Invalid placeId.")
	elseif rawlen(Given) == 0 then
		TeleportRefused("Invalid list of players for teleport.")
	end
	local List, Hole = {}, false
	for Index = 1, rawlen(Given) do
		local Item = rawget(Given, Index)
		if Item == nil then
			Hole = true
		elseif not Item:IsA("Player") then
			TeleportRefused(`Invalid player for teleport. The invalid instance name is {Item.Name}.`)
		else
			table.insert(List, Item)
		end
	end
	if Hole then
		TeleportRefused("TeleportPartyAsync error: A supplied instance is null.")
	elseif not Handler then
		if not coroutine.isyieldable() then
			error("thread is not yieldable", 0)
		end
		Missing("TeleportService", "TeleportAsync")
		return nil
	end
	local Free = false
	for _, Player in List do
		local Asks = TeleportCounts[Player]
		if not Asks then
			Asks = { Count = 0, Ended = 0, Pending = {} }
			TeleportCounts[Player] = Asks
		end
		local Busy = UnderWay(Asks)
		if not Busy and Now() - Asks.Ended >= TELEPORT_REQUESTS_RESET then
			Asks.Count = 0
		end
		Free = Free or (not Busy and Asks.Count < TELEPORT_REQUESTS)
	end
	if not Free then
		R.Charge(R.Cost.TeleportThrottled)
		error("All players in teleport request are already in progress or throttled.", 0)
	end
	R.Charge(R.Cost.TeleportAsked)
	if not coroutine.isyieldable() then
		task.spawn(pcall, Teleported, Self, PlaceId, List, Options, Set)
		error("thread is not yieldable", 0)
	end
	return Teleported(Self, PlaceId, List, Options, Set)
end)

for _, Name in { "ReserveServer", "ReserveServerAsync" } do
	Method("TeleportService", Name, function(_, ...)
		local PlaceId = R.PlaceArgument(...)
		if not coroutine.isyieldable() then
			error("thread is not yieldable", 0)
		elseif not Handler then
			Missing("TeleportService", Name)
			return nil
		end
		R.Charge(R.Cost.ReserveAsked)
		local Failure = Answer({ Service = "TeleportService", Method = Name, PlaceId = PlaceId })
		task.wait()
		if Failure then
			error(Failure, 0)
		end
		return NewReservedServer()
	end)
end

-- Player:Kick: the player stays about a second, until the server's timer closes its connection, then leaves (PlayerRemoving, its character's removal) as the engine's own step that no script pays for (services/players.rs kick: 62 frames at 60 Hz, as a 0.747 server whose client ran in a process of its own)

Method("Player", "Kick", function(Self, Message)
	if Message ~= nil and type(Message) ~= "string" then
		Raise(`Unable to cast {typeof(Message)} to string`)
	end
	-- (a second Kick before it leaves changes nothing; a player out of Players is not kicked)
	if Self.Parent == Players then
		R.Kick(Self)
	end
	-- (nothing fires at the call: Parent, Character and GetPlayers stay as they were until the leave)
end)

-- Player:GetJoinData: the join data a harness gave the player (Context.SetJoinData, through R.SetJoinData)
-- before it joined, as a teleport would have carried it (TeleportData, Members, SourcePlaceId, ...). Kept
-- as a copy of JSON-like data, as a teleport serialises it, and every call returns a fresh copy; a player
-- given none gets an empty table.

local JoinData = setmetatable({}, { __mode = "k" })

Method("Player", "GetJoinData", function(Self)
	local Given = JoinData[Self]
	return if Given then Clone(Given) else {}
end)

R.SetJoinData = function(Player, Given)
	if typeof(Player) ~= "Instance" or not Player:IsA("Player") then
		error("SetJoinData: a Player expected", 2)
	end
	if Given == nil then
		JoinData[Player] = nil
		return
	end
	local Copy, Size, Bad = Stored(Given, 1)
	if Size == math.huge then
		error(`SetJoinData: {PAST_GUARD}`, 2)
	elseif type(Copy) ~= "table" or Bad then
		error(`SetJoinData: join data is a table of JSON-like data{if Bad then ` (not {Bad})` else ""}`, 2)
	end
	JoinData[Player] = Copy
end

-- Players:CreateHumanoidModelFromDescription(Async) with Enum.HumanoidRigType.R6: offline there is no
-- avatar to fetch, so a server builds the default blocky R6 rig Roblox's documentation describes (a
-- HumanoidRootPart, Torso, Head and four limbs at their standard sizes, joined by the standard Motor6Ds,
-- named after nothing: the caller names it); server code reads its parts (PrimaryPart, the root). R15
-- and the client keep services.luau's bare Model with a Humanoid.

local R6_PARTS = {
	{ "HumanoidRootPart", Vector3.new(2, 2, 1), CFrame.new(0, 3, 0) },
	{ "Torso", Vector3.new(2, 2, 1), CFrame.new(0, 3, 0) },
	{ "Head", Vector3.new(2, 1, 1), CFrame.new(0, 4.5, 0) },
	{ "Left Arm", Vector3.new(1, 2, 1), CFrame.new(-1.5, 3, 0) },
	{ "Right Arm", Vector3.new(1, 2, 1), CFrame.new(1.5, 3, 0) },
	{ "Left Leg", Vector3.new(1, 2, 1), CFrame.new(-0.5, 1, 0) },
	{ "Right Leg", Vector3.new(1, 2, 1), CFrame.new(0.5, 1, 0) },
}
local R6_JOINTS = {
	{ "RootJoint", "HumanoidRootPart", "Torso", CFrame.new(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, -0), CFrame.new(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, -0) },
	{ "Neck", "Torso", "Head", CFrame.new(0, 1, 0, -1, 0, 0, 0, 0, 1, 0, 1, -0), CFrame.new(0, -0.5, 0, -1, 0, 0, 0, 0, 1, 0, 1, -0) },
	{ "Left Shoulder", "Torso", "Left Arm", CFrame.new(-1, 0.5, 0, -0, -0, -1, 0, 1, 0, 1, 0, 0), CFrame.new(0.5, 0.5, 0, -0, -0, -1, 0, 1, 0, 1, 0, 0) },
	{ "Right Shoulder", "Torso", "Right Arm", CFrame.new(1, 0.5, 0, 0, 0, 1, 0, 1, 0, -1, -0, -0), CFrame.new(-0.5, 0.5, 0, 0, 0, 1, 0, 1, 0, -1, -0, -0) },
	{ "Left Hip", "Torso", "Left Leg", CFrame.new(-1, -1, 0, -0, -0, -1, 0, 1, 0, 1, 0, 0), CFrame.new(-0.5, 1, 0, -0, -0, -1, 0, 1, 0, 1, 0, 0) },
	{ "Right Hip", "Torso", "Right Leg", CFrame.new(1, -1, 0, 0, 0, 1, 0, 1, 0, -1, -0, -0), CFrame.new(0.5, 1, 0, 0, 0, 1, 0, 1, 0, -1, -0, -0) },
}

local function R6Rig()
	local Model = Create("Model")
	local Parts = {}
	for _, Spec in R6_PARTS do
		local Part = Create("Part")
		Part.Name = Spec[1]
		Part.Size = Spec[2]
		Part.CFrame = Spec[3]
		if Spec[1] == "HumanoidRootPart" then
			Part.Transparency = 1
		end
		R.SetParent(Part, Model)
		Parts[Spec[1]] = Part
	end
	for _, Spec in R6_JOINTS do
		local Joint = Create("Motor6D")
		Joint.Name = Spec[1]
		Joint.Part0 = Parts[Spec[2]]
		Joint.Part1 = Parts[Spec[3]]
		Joint.C0 = Spec[4]
		Joint.C1 = Spec[5]
		R.SetParent(Joint, if Spec[1] == "RootJoint" then Parts.HumanoidRootPart else Parts.Torso)
	end
	local Humanoid = Create("Humanoid")
	Humanoid.RigType = Enum.HumanoidRigType.R6
	R.SetParent(Humanoid, Model)
	Model.PrimaryPart = Parts.HumanoidRootPart
	return Model
end

for _, Name in { "CreateHumanoidModelFromDescription", "CreateHumanoidModelFromDescriptionAsync" } do
	Method("Players", Name, function(_, Description, RigType)
		-- (the arguments are checked as a client checks them before this runs, lua/arguments.rs CHECKED_STAND_INS: a HumanoidDescription,
		-- and the rig type as an item, an item's name or its number)
		local R6 = Enum.HumanoidRigType.R6
		if RigType == R6 or RigType == R6.Name or RigType == R6.Value then
			return R6Rig()
		end
		local Model = Create("Model")
		R.SetParent(Create("Humanoid"), Model)
		return Model
	end)
end

-- InsertService:LoadAsset: a run is offline, so every request fails as a failed load does on Roblox (the
-- documentation's failure mode: it raises), after the request's frame. Not emulating it returned nil,
-- which no Roblox call returns, so callers that pcall it read the nil as an asset.

Method("InsertService", "LoadAsset", function(_, AssetId)
	-- (its argument is checked as a client checks it before this runs: lua/arguments.rs CHECKED_STAND_INS)
	--
	--
	task.wait()
	error(`InsertService:LoadAsset: asset {AssetId} cannot be loaded offline`, 0)
end)

-- InsertService:LoadAssetVersion and AssetService:LoadAssetAsync fail the same way, after the request's
-- frame: a caller that retries a failed load (a live server's asset bundle loader) yields between tries
-- as it does on Roblox, instead of failing at once and retrying in the same frame until the C stack
-- runs out.

Method("InsertService", "LoadAssetVersion", function(_, AssetVersionId)
	-- (checked as LoadAsset's)
	--
	--
	task.wait()
	error(`InsertService:LoadAssetVersion: asset version {AssetVersionId} cannot be loaded offline`, 0)
end)

Method("AssetService", "LoadAssetAsync", function(_, AssetId)
	-- (checked as LoadAsset's)
	--
	--
	task.wait()
	error(`AssetService:LoadAssetAsync: asset {AssetId} cannot be loaded offline`, 0)
end)

-- Remotes, the server's side: no client runs here, so FireClient and FireAllClients (to players) send nothing and InvokeClient waits
-- until the player leaves, then raises, each reporting itself (Output missing); the client-only calls raise as Roblox's do.

local function IsPlayer(Value)
	return typeof(Value) == "Instance" and Value:IsA("Player")
end

for _, Class in { "RemoteEvent", "UnreliableRemoteEvent" } do
	Method(Class, "FireClient", function(Self, Player, ...)
		R.Sendable(select("#", ...) + 2, ...) if Self.Parent and not IsPlayer(Player) then -- (the arguments first; a parentless remote checks nothing: remote_call_order.luau)
			error("FireClient: player argument must be a Player object", 0)
		end
		if Self.Parent then Missing(Class, "FireClient") end
	end)
	Method(Class, "FireAllClients", function(Self, ...) R.Sendable(select("#", ...) + 1, ...) if Self.Parent and #R.Children(Players) > 0 then Missing(Class, "FireAllClients") end end) -- (with no player, it reaches no one, as in a client)
	Method(Class, "FireServer", function(Self, ...)
		R.Sendable(select("#", ...) + 1, ...) if Self.Parent then error("FireServer can only be called from the client", 0) end
	end)
end
Method("RemoteFunction", "InvokeServer", function(Self, ...)
	R.Sendable(select("#", ...) + 1, ...) if Self.Parent then error("InvokeServer can only be called from the client", 0) end if not coroutine.isyieldable() then error("thread is not yieldable", 0) end return coroutine.yield() -- (the arguments, the side, then the refusal; a parentless one waits: remote_call_order.luau)
end)
Method("RemoteFunction", "InvokeClient", function(Self, Player, ...)
	R.Sendable(select("#", ...) + 2, ...) if Player == nil then error("Argument 1 missing or nil", 0) elseif not IsPlayer(Player) then -- (the arguments, the player, then the refusal: remote_call_order.luau)
		error("Argument 1 is invalid: expected 'Player' instance type", 0)
	end
	if not coroutine.isyieldable() then error("thread is not yieldable", 0) end if not Self.Parent then return coroutine.yield() end if Player.Parent == Players then Missing("RemoteFunction", "InvokeClient")
		local Thread = coroutine.running()
		local Connection
		Connection = Players.PlayerRemoving:Connect(function(Leaving)
			if Leaving == Player then
				Connection:Disconnect()
				task.spawn(Thread)
			end
		end)
		coroutine.yield()
	end
	error(`Player {Player.Name} disconnected during remote call to {Self:GetFullName()}`, 0)
end)

-- The client profile's data (client_profile.rs, R.Profile.data): what a data store or a memory store structure holds when
-- the run starts, as if written before it: a version each with no user ids or metadata; memory items at the longest
-- expiration, a queue's at priority 0 in their order. Only a run whose profile has data sets these (R.StoreMade and Memory
-- call them where they make a store), so every other run's stores start empty as before. A harness may change the data while
-- the run goes on (Context.SetClientProfile, R.DataChanged): what a patch names is written at once to the stores a script has
-- got, as the profile then has it (a key it no longer has is removed, a queue's items are its list's); a store no script got
-- yet starts with the profile's data as it is then.
local function ProfileData()
	return R.Profile and R.Profile.data or {}
end

-- A data store's keys and a memory store structure's items in Data, a profile's data section or a patch's (nil: none)
local function StoreData(Data, Store)
	if Store.Kind == "Global" then
		return Data.globalDataStore
	end
	local Named = if Store.Kind == "Ordered" then Data.orderedDataStores else Data.dataStores
	local Scopes = Named and Named[Store.Name]
	return Scopes and Scopes[Store.Scope]
end
local MEMORY_SECTIONS = { HashMap = "hashMaps", SortedMap = "sortedMaps", Queue = "queues" }
local function MemoryData(Data, Kind, Name)
	local Named = Data.memoryStores and Data.memoryStores[MEMORY_SECTIONS[Kind]]
	return Named and Named[Name]
end

-- (a seed's keys in order: the versions they get are numbered in it)
local function SortedKeys(Map)
	local Keys = {}
	for Key in Map do
		table.insert(Keys, Key)
	end
	table.sort(Keys)
	return Keys
end

local function SeedItem(Kind, Structure, Key, Entry)
	local Expires = Now() + MAX_EXPIRATION
	if Kind == "Queue" then
		Structure.Serial += 1
		table.insert(Structure.Items, { Value = Clone(Entry), Expires = Expires, Priority = 0, Serial = Structure.Serial, Hidden = 0 })
	elseif Entry == nil then
		Structure.Items[Key] = nil
	else
		Structure.Items[Key] = if Kind == "SortedMap" then { Value = Clone(Entry.value), Sort = Entry.sortKey, Expires = Expires } else { Value = Clone(Entry), Expires = Expires }
	end
end

local function SeedStores()
	R.SeedStore = function(Store)
		local Seeded = StoreData(ProfileData(), Store) or {}
		for _, Key in SortedKeys(Seeded) do
			Write(Store, Key, Clone(Seeded[Key]))
		end
	end
	R.SeedMemory = function(Kind, Name, Structure)
		local Seeded = MemoryData(ProfileData(), Kind, Name) or {}
		for _, Key in if Kind == "Queue" then Seeded else SortedKeys(Seeded) do
			SeedItem(Kind, Structure, Key, if Kind == "Queue" then Key else Seeded[Key])
		end
	end
end
if R.Profile and R.Profile.data then
	SeedStores()
end

R.DataChanged = function(Patch)
	SeedStores()
	local Data = ProfileData()
	for _, Store in StoreList do
		local Held = StoreData(Data, Store) or {}
		for _, Key in SortedKeys(StoreData(Patch, Store) or {}) do
			if Held[Key] ~= nil then
				Write(Store, Key, Clone(Held[Key]))
			elseif Current(Store.Keys[Key]) and Store.Kind == "Ordered" then
				Store.Keys[Key] = nil
			elseif Current(Store.Keys[Key]) then
				Write(Store, Key, nil, nil, nil, true)
			end
		end
	end
	for Kind, Structures in MemoryStores do
		for Name, Structure in Structures do
			local Changed, Held = MemoryData(Patch, Kind, Name), MemoryData(Data, Kind, Name) or {}
			if Changed and Kind == "Queue" then
				table.clear(Structure.Items)
				for _, Entry in Held do
					SeedItem(Kind, Structure, nil, Entry)
				end
			elseif Changed then
				for Key in Changed do
					SeedItem(Kind, Structure, Key, Held[Key])
				end
			end
		end
	end
end

-- Context.OnRequest's handler, set by the harness in the Studio VM (`--identity 4`, lua/vms.rs), for a request of the game's code:
-- it runs in its own VM at its identity (the context of the thread that set it), on a thread of its own, and the request waits
-- for it to end (resumed at the next deferred point, as a BindableFunction's caller is); what it returns or raises is answered as
-- a handler on the requesting thread's is. (A cancel of the requesting thread leaves it running.)
local RunRequest
R.AnswerIn = function(Registrar, Handler, Request)
	local Done, Ok, Failure = R.RunAs(Registrar, RunRequest, Handler, Request)
	if Done then return Ok, Failure end
	local Caller, Outcome = coroutine.running(), nil
	R.AwaitAs(Ok, function(Ended) Outcome = Ended; R.Defer(Caller) end)
	coroutine.yield()
	return table.unpack(Outcome, 2, Outcome.n)
end
RunRequest = ({ function(Handler, Request) return xpcall(Handler, debug.traceback, Request) end })[1]

-- Characters: Player:LoadCharacter and its family, and the loads the engine makes itself (Players.CharacterAutoLoads: a joining
-- player's at the next frame, a dead one's after RespawnTime: services/players.rs). Measured in roblox-sim 0.747 sessions of a
-- server and a client (tools/parity/probes/loopback/character_load.luau, character_spawn.luau; docs/engine.md "Characters"):
--
-- - What loads: a copy of StarterPlayer's StarterCharacter (a Model) when there is one; else the default rig of the game's avatar
--   type (StarterPlayer.GameSettingsAvatar): R6's Parts and Motor6Ds, as Roblox's documentation has them, with the attachments,
--   the head's mesh and face and the Humanoid's Status a server gives them; R15's default body as a server builds it without the
--   avatar's appearance (R15_BODY, measured: character_r15.luau), also when the appearance is asked for, as the avatar's own body,
--   accessories and clothing are its assets (reported: Output `missing`). The copy is named
--   after the player, not archivable, its Humanoid's DisplayName the player's; a default rig's Humanoid takes StarterPlayer's
--   StarterHumanoid's values (its Health too) when there is one. Then copies of StarterCharacterScripts' children in their order,
--   then the default Health Script and Animate LocalScript unless a copy has that name (an Animate copy gets its
--   ScaleDampeningPercent, and on R15 its mood, added), and an Animator under the Humanoid when it has none.
-- - Where: the player's RespawnLocation when it is an enabled SpawnLocation in the Workspace the player may use (a Neutral one,
--   or its team's colour), else one of those it may use picked at random, else (0, 100, 0); on a spawn a random point of its top,
--   or its centre when the top is small for the character (Place); the character turned to the spawn's heading, the lowest point
--   of its parts 0.01 above the point. A spawn with a Duration gives the character a ForceField for that long.
-- - When: a load that takes the avatar's appearance (Player.CanLoadCharacterAppearance on, no StarterCharacter) waits for it on
--   R15, 11 frames for LoadCharacter and 29 for LoadCharacterAsync (10 to 12 and 27 to 30 measured: Roblox's web), 1 for a
--   description's; then it spawns, CharacterAppearanceLoaded among its events. On R6 it spawns at once and the appearance's event
--   comes 11 frames later. Without the appearance nothing waits and that event never fires. The spawn's events are
--   services/players.rs load_character's.
-- - The price: the caller pays Cost.CharacterLoadBase and Cost.CharacterLoadPart for each part of the copy, or the default R15
--   rig's Cost.CharacterLoadR15, at the call; the loads the engine makes itself cost no script anything.
do
	local StarterPlayer = game:GetService("StarterPlayer")
	local RunService = game:GetService("RunService")
	-- (the spawn's random picks: a xorshift of its own, so neither math.random's stream nor a Random object a harness reseeds moves)
	local SpawnSeed = 0x2545F491
	local function Draw()
		SpawnSeed = bit32.bxor(SpawnSeed, bit32.lshift(SpawnSeed, 13))
		SpawnSeed = bit32.bxor(SpawnSeed, bit32.rshift(SpawnSeed, 17))
		SpawnSeed = bit32.bxor(SpawnSeed, bit32.lshift(SpawnSeed, 5))
		return SpawnSeed / 4294967296
	end
	local Charge, Cost, RawGet = R.Charge, R.Cost, R.RawGet

	local function Make(Class, Name, Parent, Values)
		local X = Create(Class)
		X.Name = Name
		for Key, Value in Values or {} do
			X[Key] = Value
		end
		if Parent then
			R.SetParent(X, Parent)
		end
		return X
	end
	local function Attachment(Name, Parent, Position)
		return Make("Attachment", Name, Parent, { CFrame = CFrame.new(Position) })
	end

	-- The default Animate's values (its code is the client's and is not emulated: the LocalScript holds none), by rig
	local R6_ANIMATIONS = {
		{ "idle", { { "Animation1", 180435571, 9 }, { "Animation2", 180435792, 1 } } },
		{ "walk", { { "WalkAnim", 180426354 } } },
		{ "run", { { "RunAnim", 180426354 } } },
		{ "jump", { { "JumpAnim", 125750702 } } },
		{ "climb", { { "ClimbAnim", 180436334 } } },
		{ "toolnone", { { "ToolNoneAnim", 182393478 } } },
		{ "fall", { { "FallAnim", 180436148 } } },
		{ "sit", { { "SitAnim", 178130996 } } },
		{ "PlayEmote" },
		{ "ScaleDampeningPercent" },
	}
	local R15_ANIMATIONS = {
		{ "cheer", { { "CheerAnim", 507770677 } } },
		{ "climb", { { "ClimbAnim", 507765644 } } },
		{ "dance", { { "Animation1", 507771019, 10 }, { "Animation2", 507771955, 10 }, { "Animation3", 507772104, 10 } } },
		{ "dance2", { { "Animation1", 507776043, 10 }, { "Animation2", 507776720, 10 }, { "Animation3", 507776879, 10 } } },
		{ "dance3", { { "Animation1", 507777268, 10 }, { "Animation2", 507777451, 10 }, { "Animation3", 507777623, 10 } } },
		{ "fall", { { "FallAnim", 507767968 } } },
		{ "idle", { { "Animation1", 507766388, 9 }, { "Animation2", 507766666, 1 } } },
		{ "jump", { { "JumpAnim", 507765000 } } },
		{ "laugh", { { "LaughAnim", 507770818 } } },
		{ "point", { { "PointAnim", 507770453 } } },
		{ "sit", { { "SitAnim", 2506281703 } } },
		{ "toollunge", { { "ToolLungeAnim", 522638767 } } },
		{ "toolnone", { { "ToolNoneAnim", 507768375 } } },
		{ "toolslash", { { "ToolSlashAnim", 522635514 } } },
		{ "wave", { { "WaveAnim", 507770239 } } },
		{ "ScaleDampeningPercent" },
		{ "run", { { "RunAnim", 913376220 } } },
		{ "swim", { { "Swim", 913384386 } } },
		{ "swimidle", { { "SwimIdle", 913389285 } } },
		{ "walk", { { "WalkAnim", 913402848 } } },
		{ "PlayEmote" },
		{ "mood", { { "Animation1", 14366558676 } } },
	}
	local function AnimateValues(Animate, List)
		for _, Entry in List do
			if Entry[1] == "ScaleDampeningPercent" then
				Make("NumberValue", "ScaleDampeningPercent", Animate, { Value = 1 })
			elseif Entry[1] == "PlayEmote" then
				Make("BindableFunction", "PlayEmote", Animate)
			else
				local Holder = Make("StringValue", Entry[1], Animate)
				for _, Animation in Entry[2] do
					local Made = Make("Animation", Animation[1], Holder, { AnimationId = `http://www.roblox.com/asset/?id={Animation[2]}` })
					if Animation[3] then
						Make("NumberValue", "Weight", Made, { Value = Animation[3] })
					end
				end
			end
		end
	end

	local AnimateTemplates = {}
	local function DefaultAnimate(Rigged6)
		local Key = if Rigged6 then "R6" else "R15"
		local Template = AnimateTemplates[Key]
		if not Template then
			Template = Make("LocalScript", "Animate", nil)
			AnimateValues(Template, if Rigged6 then R6_ANIMATIONS else R15_ANIMATIONS)
			AnimateTemplates[Key] = Template
		end
		return Template:Clone()
	end

	-- What the default Health script does (ree's own Luau; measured: a Humanoid below MaxHealth gains 1 % of MaxHealth for each
	-- second its one-second waits take, 40 to 41.0166 after 61 frames, until it is full, and waits for a change of Health then)
	local HEALTH = [[
local Humanoid = script.Parent:WaitForChild("Humanoid")
while true do
	while Humanoid.Health < Humanoid.MaxHealth do
		local Elapsed = task.wait(1)
		local Health = Humanoid.Health
		if Health > 0 and Health < Humanoid.MaxHealth then
			Humanoid.Health = math.min(Health + Elapsed * 0.01 * Humanoid.MaxHealth, Humanoid.MaxHealth)
		end
	end
	Humanoid.HealthChanged:Wait()
end
]]

	local function BuildR6()
		local Model = Create("Model")
		local function Body(Name, Size, Position, Collides, Bottom, Top)
			return Make("Part", Name, Model, { Size = Size, CFrame = CFrame.new(Position), CanCollide = Collides, Locked = true, BottomSurface = Bottom, TopSurface = Top })
		end
		local S = Enum.SurfaceType
		local Head = Body("Head", Vector3.new(2, 1, 1), Vector3.new(0, 4.5, 0), true, S.Inlet, S.Smooth)
		Make("SpecialMesh", "Mesh", Head, { MeshType = Enum.MeshType.Head, Scale = Vector3.new(1.25, 1.25, 1.25) })
		Make("Decal", "face", Head, { Texture = "rbxasset://textures/face.png" })
		Attachment("HairAttachment", Head, Vector3.new(0, 0.6, 0))
		Attachment("HatAttachment", Head, Vector3.new(0, 0.6, 0))
		Attachment("FaceFrontAttachment", Head, Vector3.new(0, 0, -0.6))
		Attachment("FaceCenterAttachment", Head, Vector3.zero)
		local Torso = Body("Torso", Vector3.new(2, 2, 1), Vector3.new(0, 3, 0), true, S.Inlet, S.Studs)
		Make("Decal", "roblox", Torso)
		for _, Spot in { { "NeckAttachment", 0, 1, 0 }, { "BodyFrontAttachment", 0, 0, -0.5 }, { "BodyBackAttachment", 0, 0, 0.5 }, { "LeftCollarAttachment", -1, 1, 0 }, { "RightCollarAttachment", 1, 1, 0 }, { "WaistFrontAttachment", 0, -1, -0.5 }, { "WaistCenterAttachment", 0, -1, 0 }, { "WaistBackAttachment", 0, -1, 0.5 } } do
			Attachment(Spot[1], Torso, Vector3.new(Spot[2], Spot[3], Spot[4]))
		end
		local LeftArm = Body("Left Arm", Vector3.new(1, 2, 1), Vector3.new(-1.5, 3, 0), false, S.Inlet, S.Studs)
		Attachment("LeftShoulderAttachment", LeftArm, Vector3.new(0, 1, 0))
		Attachment("LeftGripAttachment", LeftArm, Vector3.new(0, -1, 0))
		local RightArm = Body("Right Arm", Vector3.new(1, 2, 1), Vector3.new(1.5, 3, 0), false, S.Inlet, S.Studs)
		Attachment("RightShoulderAttachment", RightArm, Vector3.new(0, 1, 0))
		Attachment("RightGripAttachment", RightArm, Vector3.new(0, -1, 0))
		local LeftLeg = Body("Left Leg", Vector3.new(1, 2, 1), Vector3.new(-0.5, 1, 0), false, S.Smooth, S.Studs)
		Attachment("LeftFootAttachment", LeftLeg, Vector3.new(0, -1, 0))
		local RightLeg = Body("Right Leg", Vector3.new(1, 2, 1), Vector3.new(0.5, 1, 0), false, S.Smooth, S.Studs)
		Attachment("RightFootAttachment", RightLeg, Vector3.new(0, -1, 0))
		local Humanoid = Make("Humanoid", "Humanoid", Model, { RigType = Enum.HumanoidRigType.R6, HipHeight = 0 })
		Make("Status", "Status", Humanoid)
		Make("Animator", "Animator", Humanoid)
		local Root = Body("HumanoidRootPart", Vector3.new(2, 2, 1), Vector3.new(0, 3, 0), false, S.Smooth, S.Smooth)
		Root.Transparency = 1
		Attachment("RootAttachment", Root, Vector3.zero)
		local Up = CFrame.new(0, 0, 0, -1, 0, 0, 0, 0, 1, 0, 1, -0)
		local Right = CFrame.new(0, 0, 0, 0, 0, 1, 0, 1, 0, -1, -0, -0)
		local Left = CFrame.new(0, 0, 0, -0, -0, -1, 0, 1, 0, 1, 0, 0)
		local function Joint(Name, Parent, Part0, Part1, C0, C1)
			Make("Motor6D", Name, Parent, { Part0 = Part0, Part1 = Part1, C0 = C0, C1 = C1, MaxVelocity = 0.1 })
		end
		Joint("Right Shoulder", Torso, Torso, RightArm, CFrame.new(1, 0.5, 0) * Right, CFrame.new(-0.5, 0.5, 0) * Right)
		Joint("Left Shoulder", Torso, Torso, LeftArm, CFrame.new(-1, 0.5, 0) * Left, CFrame.new(0.5, 0.5, 0) * Left)
		Joint("Right Hip", Torso, Torso, RightLeg, CFrame.new(1, -1, 0) * Right, CFrame.new(0.5, 1, 0) * Right)
		Joint("Left Hip", Torso, Torso, LeftLeg, CFrame.new(-1, -1, 0) * Left, CFrame.new(-0.5, 1, 0) * Left)
		Joint("Neck", Torso, Torso, Head, CFrame.new(0, 1, 0) * Up, CFrame.new(0, -0.5, 0) * Up)
		Joint("RootJoint", Root, Root, Torso, Up, Up)
		Model.PrimaryPart = Head
		return Model
	end
	local R6Template
	local function R6Rig()
		R6Template = R6Template or BuildR6()
		local Model = R6Template:Clone()
		return Model, Model:FindFirstChildOfClass("Humanoid")
	end

	-- The default R15 body (StarterPlayer.GameSettingsAvatar R15, no StarterCharacter): what a 0.747 server builds without the
	-- avatar's appearance, in its order, each value as read off the live instances (tools/parity/probes/loopback/character_r15.luau,
	-- two captures alike; a value its class has by default is left out). These are measured numbers: the meshes', the face's and the
	-- cages' ids are the content ids a client reads as text, and ree stores no asset of them nor fetches one. Each { class, name,
	-- values, children }; a value { "<path>" } names another instance of the body (a joint's attachment, a NoCollisionConstraint's
	-- part). The parts take their places from their joints, walked from the root part (R15Rig).
	local V, F = Vector3.new, CFrame.new
	local R15_BODY = {
		{ "Part", "HumanoidRootPart", { Size = V(2, 2, 1), Transparency = 1 }, {
			{ "Attachment", "RootRigAttachment", { CFrame = F(0, -1, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(0, -0.349999994, 0) } },
			} },
			{ "Vector3Value", "OriginalSize", { Value = V(2, 2, 1) } },
			{ "Attachment", "RootAttachment", {} },
		} },
		{ "MeshPart", "LeftHand", { Size = V(1, 0.300100327, 1), CanCollide = false, MeshId = "https://assetdelivery.roblox.com/v1/asset/?id=7430070991", RenderFidelity = Enum.RenderFidelity.Precise }, {
			{ "WrapTarget", "LeftHand", { CageMeshId = "https://assetdelivery.roblox.com/v1/asset/?id=7430071100", CageOrigin = F(-0.00420951843, -0.0136560798, -0.00600343943, 1, 0, 0, 0, 1, 0, 0, 0, 1), ImportOrigin = F(1.50420952, -0.132810175, 0.0062533021, 1, 0, 0, 0, 1, 0, 0, 0, 1) } },
			{ "Attachment", "LeftWristRigAttachment", { CFrame = F(0.000478982925, 0.125045404, 5.96046448e-08, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(0.000478982925, 0.125045404, 5.96046448e-08) } },
			} },
			{ "Attachment", "LeftGripAttachment", { CFrame = F(0, -0.149954513, -1.46306121e-07, 1, 0, -0, 0, 6.12323426e-17, 1, 0, -1, 6.12323426e-17) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(0, -0.149954513, -1.46306121e-07) } },
			} },
			{ "Vector3Value", "OriginalSize", { Value = V(1, 0.300100327, 1) } },
			{ "AnimationConstraint", "LeftWrist", { Attachment0 = { "LeftLowerArm.LeftWristRigAttachment" }, Attachment1 = { "LeftHand.LeftWristRigAttachment" }, IsKinematic = true, MaxForce = 0, MaxTorque = 3000 } },
			{ "BallSocketConstraint", "LeftWristBallSocket", { Attachment0 = { "LeftLowerArm.LeftWristRigAttachment" }, Attachment1 = { "LeftHand.LeftWristRigAttachment" }, LimitsEnabled = true, UpperAngle = 30, TwistLimitsEnabled = true, TwistLowerAngle = -10, TwistUpperAngle = 10, MaxFrictionTorque = 15.1932898 } },
		} },
		{ "MeshPart", "RightHand", { Size = V(1, 0.300100327, 1), CanCollide = false, MeshId = "https://assetdelivery.roblox.com/v1/asset/?id=7430070997", RenderFidelity = Enum.RenderFidelity.Precise }, {
			{ "WrapTarget", "RightHand", { CageMeshId = "https://assetdelivery.roblox.com/v1/asset/?id=7430071147", CageOrigin = F(0.00420951843, -0.0136560798, -0.00600343943, 1, 0, 0, 0, 1, 0, 0, 0, 1), ImportOrigin = F(-1.50420952, -0.132810175, 0.0062533021, 1, 0, 0, 0, 1, 0, 0, 0, 1) } },
			{ "Attachment", "RightWristRigAttachment", { CFrame = F(3.57627869e-07, 0.125045404, 5.96046448e-08, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(3.57627869e-07, 0.125045404, 5.96046448e-08) } },
			} },
			{ "Attachment", "RightGripAttachment", { CFrame = F(0, -0.149954513, -1.46306121e-07, 1, 0, -0, 0, 6.12323426e-17, 1, 0, -1, 6.12323426e-17) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(0, -0.149954513, -1.46306121e-07) } },
			} },
			{ "Vector3Value", "OriginalSize", { Value = V(1, 0.300100327, 1) } },
			{ "AnimationConstraint", "RightWrist", { Attachment0 = { "RightLowerArm.RightWristRigAttachment" }, Attachment1 = { "RightHand.RightWristRigAttachment" }, IsKinematic = true, MaxForce = 0, MaxTorque = 3000 } },
			{ "BallSocketConstraint", "RightWristBallSocket", { Attachment0 = { "RightLowerArm.RightWristRigAttachment" }, Attachment1 = { "RightHand.RightWristRigAttachment" }, LimitsEnabled = true, UpperAngle = 30, TwistLimitsEnabled = true, TwistLowerAngle = -10, TwistUpperAngle = 10, MaxFrictionTorque = 15.1932898 } },
		} },
		{ "MeshPart", "LeftLowerArm", { Size = V(1, 1.05189896, 1), CanCollide = false, MeshId = "https://assetdelivery.roblox.com/v1/asset/?id=7430071005", RenderFidelity = Enum.RenderFidelity.Precise }, {
			{ "WrapTarget", "LeftLowerArm", { CageMeshId = "https://assetdelivery.roblox.com/v1/asset/?id=7430071121", CageOrigin = F(-0.00421285629, -0.258845925, -0.00600349903, 1, 0, 0, 0, 1, 0, 0, 0, 1), ImportOrigin = F(1.50421286, -0.513620734, 0.0062533617, 1, 0, 0, 0, 1, 0, 0, 0, 1) } },
			{ "Attachment", "LeftElbowRigAttachment", { CFrame = F(0.000478625298, 0.258688211, 7.64462551e-20, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(0.000478625298, 0.258688211, 7.64462551e-20) } },
			} },
			{ "Attachment", "LeftWristRigAttachment", { CFrame = F(0.000478625298, -0.5009287, 7.64462551e-20, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(0.000478625298, -0.5009287, 7.64462551e-20) } },
			} },
			{ "Vector3Value", "OriginalSize", { Value = V(1, 1.05189896, 1) } },
			{ "AnimationConstraint", "LeftElbow", { Attachment0 = { "LeftUpperArm.LeftElbowRigAttachment" }, Attachment1 = { "LeftLowerArm.LeftElbowRigAttachment" }, IsKinematic = true, MaxForce = 0, MaxTorque = 3000 } },
			{ "BallSocketConstraint", "LeftElbowBallSocket", { Attachment0 = { "LeftUpperArm.LeftElbowRigAttachment" }, Attachment1 = { "LeftLowerArm.LeftElbowRigAttachment" }, LimitsEnabled = true, UpperAngle = 20, TwistLimitsEnabled = true, TwistLowerAngle = 5, TwistUpperAngle = 120, MaxFrictionTorque = 52.4477539 } },
		} },
		{ "MeshPart", "RightLowerArm", { Size = V(1, 1.05189896, 1), CanCollide = false, MeshId = "https://assetdelivery.roblox.com/v1/asset/?id=7430071013", RenderFidelity = Enum.RenderFidelity.Precise }, {
			{ "WrapTarget", "RightLowerArm", { CageMeshId = "https://assetdelivery.roblox.com/v1/asset/?id=7430071157", CageOrigin = F(0.00421285629, -0.258845925, -0.00600349903, 1, 0, 0, 0, 1, 0, 0, 0, 1), ImportOrigin = F(-1.50421286, -0.513620734, 0.0062533617, 1, 0, 0, 0, 1, 0, 0, 0, 1) } },
			{ "Attachment", "RightElbowRigAttachment", { CFrame = F(1.1920929e-07, 0.258579493, 7.64462551e-20, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(1.1920929e-07, 0.258579493, 7.64462551e-20) } },
			} },
			{ "Attachment", "RightWristRigAttachment", { CFrame = F(1.1920929e-07, -0.5009287, -6.86244753e-18, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(1.1920929e-07, -0.5009287, -6.86244753e-18) } },
			} },
			{ "Vector3Value", "OriginalSize", { Value = V(1, 1.05189896, 1) } },
			{ "AnimationConstraint", "RightElbow", { Attachment0 = { "RightUpperArm.RightElbowRigAttachment" }, Attachment1 = { "RightLowerArm.RightElbowRigAttachment" }, IsKinematic = true, MaxForce = 0, MaxTorque = 3000 } },
			{ "BallSocketConstraint", "RightElbowBallSocket", { Attachment0 = { "RightUpperArm.RightElbowRigAttachment" }, Attachment1 = { "RightLowerArm.RightElbowRigAttachment" }, LimitsEnabled = true, UpperAngle = 20, TwistLimitsEnabled = true, TwistLowerAngle = 5, TwistUpperAngle = 120, MaxFrictionTorque = 52.4477539 } },
		} },
		{ "MeshPart", "LeftUpperArm", { Size = V(1, 1.16869926, 1), CanCollide = false, MeshId = "https://assetdelivery.roblox.com/v1/asset/?id=7430071044", RenderFidelity = Enum.RenderFidelity.Precise }, {
			{ "WrapTarget", "LeftUpperArm", { CageMeshId = "https://assetdelivery.roblox.com/v1/asset/?id=7430071112", CageOrigin = F(-0.00420308113, 0.133502245, -0.00600352883, 1, 0, 0, 0, 1, 0, 0, 0, 1), ImportOrigin = F(1.50420308, -1.49866891, 0.0062533915, 1, 0, 0, 0, 1, 0, 0, 0, 1) } },
			{ "Attachment", "LeftShoulderRigAttachment", { CFrame = F(0.500000358, 0.394326687, 8.94069672e-08, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(0.500000358, 0.394326687, 8.94069672e-08) } },
				{ "Attachment", "JointRotation", { CFrame = F(0, 0, 0, 0, -1, -0, -1, 0, -0, 0, 0, -1) } },
			} },
			{ "Attachment", "LeftElbowRigAttachment", { CFrame = F(0.000479221344, -0.334056377, 8.94069672e-08, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(0.000479221344, -0.334056377, 8.94069672e-08) } },
			} },
			{ "Attachment", "LeftShoulderAttachment", { CFrame = F(2.38418579e-07, 0.584326625, -2.70968314e-08, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(2.38418579e-07, 0.584326625, -2.70968314e-08) } },
			} },
			{ "Vector3Value", "OriginalSize", { Value = V(1, 1.16869926, 1) } },
			{ "NoCollisionConstraint", "LeftHandNoCollision", { Part0 = { "LeftUpperArm" }, Part1 = { "LeftHand" } } },
			{ "AnimationConstraint", "LeftShoulder", { Attachment0 = { "UpperTorso.LeftShoulderRigAttachment" }, Attachment1 = { "LeftUpperArm.LeftShoulderRigAttachment" }, IsKinematic = true, MaxForce = 0, MaxTorque = 3000 } },
			{ "BallSocketConstraint", "LeftShoulderBallSocket", { Attachment0 = { "UpperTorso.LeftShoulderRigAttachment.JointRotation" }, Attachment1 = { "LeftUpperArm.LeftShoulderRigAttachment.JointRotation" }, LimitsEnabled = true, UpperAngle = 110, TwistLimitsEnabled = true, TwistLowerAngle = -85, TwistUpperAngle = 85, MaxFrictionTorque = 44.9903984 } },
		} },
		{ "MeshPart", "RightUpperArm", { Size = V(1, 1.16869926, 1), CanCollide = false, MeshId = "https://assetdelivery.roblox.com/v1/asset/?id=7430071041", RenderFidelity = Enum.RenderFidelity.Precise }, {
			{ "WrapTarget", "RightUpperArm", { CageMeshId = "https://assetdelivery.roblox.com/v1/asset/?id=7430071148", CageOrigin = F(0.00421094894, 0.133502245, -0.00600349903, 1, 0, 0, 0, 1, 0, 0, 0, 1), ImportOrigin = F(-1.50421095, -1.49866891, 0.0062533617, 1, 0, 0, 0, 1, 0, 0, 0, 1) } },
			{ "Attachment", "RightShoulderRigAttachment", { CFrame = F(-0.500000715, 0.394326687, 8.94069672e-08, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(-0.500000715, 0.394326687, 8.94069672e-08) } },
				{ "Attachment", "JointRotation", { CFrame = F(0, 0, 0, 0, 1, -0, -1, 0, 0, 0, 0, 1) } },
			} },
			{ "Attachment", "RightElbowRigAttachment", { CFrame = F(-5.96046448e-07, -0.334165096, 8.94069672e-08, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(-5.96046448e-07, -0.334165096, 8.94069672e-08) } },
			} },
			{ "Attachment", "RightShoulderAttachment", { CFrame = F(-8.34465027e-07, 0.584326625, -2.70968314e-08, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(-8.34465027e-07, 0.584326625, -2.70968314e-08) } },
			} },
			{ "Vector3Value", "OriginalSize", { Value = V(1, 1.16869926, 1) } },
			{ "NoCollisionConstraint", "RightHandNoCollision", { Part0 = { "RightUpperArm" }, Part1 = { "RightHand" } } },
			{ "AnimationConstraint", "RightShoulder", { Attachment0 = { "UpperTorso.RightShoulderRigAttachment" }, Attachment1 = { "RightUpperArm.RightShoulderRigAttachment" }, IsKinematic = true, MaxForce = 0, MaxTorque = 3000 } },
			{ "BallSocketConstraint", "RightShoulderBallSocket", { Attachment0 = { "UpperTorso.RightShoulderRigAttachment.JointRotation" }, Attachment1 = { "RightUpperArm.RightShoulderRigAttachment.JointRotation" }, LimitsEnabled = true, UpperAngle = 110, TwistLimitsEnabled = true, TwistLowerAngle = -85, TwistUpperAngle = 85, MaxFrictionTorque = 44.9903984 } },
		} },
		{ "MeshPart", "LeftFoot", { Size = V(1, 0.299999237, 1), CanCollide = false, MeshId = "https://assetdelivery.roblox.com/v1/asset/?id=7430071039", RenderFidelity = Enum.RenderFidelity.Precise }, {
			{ "WrapTarget", "LeftFoot", { CageMeshId = "https://assetdelivery.roblox.com/v1/asset/?id=7430071146", CageOrigin = F(-0.00130337477, -0.0306925774, -0.00650319457, 1, 0, 0, 0, 1, 0, 0, 0, 1), ImportOrigin = F(0.501303375, 1.88417578, 0.0062533319, 1, 0, 0, 0, 1, 0, 0, 0, 1) } },
			{ "Attachment", "LeftAnkleRigAttachment", { CFrame = F(-1.78813934e-07, 0.101939693, -1.7222776e-06, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(-1.78813934e-07, 0.101939678, -1.7222776e-06) } },
			} },
			{ "Attachment", "LeftFootAttachment", { CFrame = F(0.0182774365, -0.153460264, -0.0502638631, 1, 1.22464685e-16, -1.22464685e-16, -1.22464685e-16, 1, -1.22464685e-16, 1.22464685e-16, 1.22464685e-16, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(0.0182774365, -0.153460264, -0.0502638631) } },
			} },
			{ "Vector3Value", "OriginalSize", { Value = V(1, 0.299999237, 1) } },
			{ "AnimationConstraint", "LeftAnkle", { Attachment0 = { "LeftLowerLeg.LeftAnkleRigAttachment" }, Attachment1 = { "LeftFoot.LeftAnkleRigAttachment" }, IsKinematic = true, MaxForce = 0, MaxTorque = 3000 } },
			{ "BallSocketConstraint", "LeftAnkleBallSocket", { Attachment0 = { "LeftLowerLeg.LeftAnkleRigAttachment" }, Attachment1 = { "LeftFoot.LeftAnkleRigAttachment" }, LimitsEnabled = true, UpperAngle = 10, TwistLimitsEnabled = true, TwistLowerAngle = -10, TwistUpperAngle = 10, MaxFrictionTorque = 24.0429726 } },
		} },
		{ "MeshPart", "LeftLowerLeg", { Size = V(1, 1.19309998, 1), CanCollide = false, MeshId = "https://assetdelivery.roblox.com/v1/asset/?id=7430071049", RenderFidelity = Enum.RenderFidelity.Precise }, {
			{ "WrapTarget", "LeftLowerLeg", { CageMeshId = "https://assetdelivery.roblox.com/v1/asset/?id=7430071153", CageOrigin = F(-0.00129973888, -0.08555305, -0.00650322437, 1, 0, 0, 0, 1, 0, 0, 0, 1), ImportOrigin = F(0.501299739, 1.28998649, 0.0062533617, 1, 0, 0, 0, 1, 0, 0, 0, 1) } },
			{ "Attachment", "LeftKneeRigAttachment", { CFrame = F(2.98023224e-08, 0.379018486, -1.60860594e-07, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(2.98023224e-08, 0.379018426, -1.60860594e-07) } },
			} },
			{ "Attachment", "LeftAnkleRigAttachment", { CFrame = F(-1.1920929e-07, -0.547157228, -2.21401592e-06, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(-1.1920929e-07, -0.547157168, -2.21401592e-06) } },
			} },
			{ "Vector3Value", "OriginalSize", { Value = V(1, 1.19309998, 1) } },
			{ "AnimationConstraint", "LeftKnee", { Attachment0 = { "LeftUpperLeg.LeftKneeRigAttachment" }, Attachment1 = { "LeftLowerLeg.LeftKneeRigAttachment" }, IsKinematic = true, MaxForce = 0, MaxTorque = 3000 } },
			{ "BallSocketConstraint", "LeftKneeBallSocket", { Attachment0 = { "LeftUpperLeg.LeftKneeRigAttachment" }, Attachment1 = { "LeftLowerLeg.LeftKneeRigAttachment" }, LimitsEnabled = true, UpperAngle = 5, TwistLimitsEnabled = true, TwistLowerAngle = -120, TwistUpperAngle = -5, MaxFrictionTorque = 63.8612785 } },
		} },
		{ "MeshPart", "UpperTorso", { Size = V(2, 1.60000038, 1), MeshId = "https://assetdelivery.roblox.com/v1/asset/?id=7430071038", RenderFidelity = Enum.RenderFidelity.Precise }, {
			{ "WrapTarget", "UpperTorso", { CageMeshId = "https://assetdelivery.roblox.com/v1/asset/?id=7430071117", CageOrigin = F(0, -0.022911191, -0.00824287534, 1, 0, 0, 0, 1, 0, 0, 0, 1), ImportOrigin = F(0, -1.1736058, 0.00799301267, 1, 0, 0, 0, 1, 0, 0, 0, 1) } },
			{ "Attachment", "WaistRigAttachment", { CFrame = F(-5.96046448e-08, -0.799985707, 1.1920929e-07, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(-5.96046448e-08, -0.799985707, 1.1920929e-07) } },
			} },
			{ "Attachment", "NeckRigAttachment", { CFrame = F(-5.96046448e-08, 0.800017118, 1.1920929e-07, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(-5.96046448e-08, 0.800017118, 1.1920929e-07) } },
			} },
			{ "Attachment", "LeftShoulderRigAttachment", { CFrame = F(-1, 0.56301713, 1.1920929e-07, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(-1, 0.56301713, 1.1920929e-07) } },
				{ "Attachment", "JointRotation", { CFrame = F(0, 0, 0, -1, 0, 0, 0, 1, 0, 0, 0, -1) } },
			} },
			{ "Attachment", "RightShoulderRigAttachment", { CFrame = F(0.99999994, 0.56301713, 1.1920929e-07, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(0.99999994, 0.56301713, 1.1920929e-07) } },
				{ "Attachment", "JointRotation", {} },
			} },
			{ "Attachment", "BodyFrontAttachment", { CFrame = F(-5.96046448e-08, -0.199985683, -0.499999881, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(-5.96046448e-08, -0.199985683, -0.499999881) } },
			} },
			{ "Attachment", "BodyBackAttachment", { CFrame = F(-5.96046448e-08, -0.199985683, 0.5, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(-5.96046448e-08, -0.199985683, 0.5) } },
			} },
			{ "Attachment", "LeftCollarAttachment", { CFrame = F(-0.999999881, 0.800016999, -7.27397378e-08, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(-0.999999881, 0.800016999, -7.27397378e-08) } },
			} },
			{ "Attachment", "NeckAttachment", { CFrame = F(-5.05859497e-08, 0.800017118, 7.11172419e-08, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(-5.05859497e-08, 0.800017118, 7.11172419e-08) } },
			} },
			{ "Attachment", "RightCollarAttachment", { CFrame = F(0.99999994, 0.800016761, 4.61295997e-08, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(0.99999994, 0.800016761, 4.61295997e-08) } },
			} },
			{ "Vector3Value", "OriginalSize", { Value = V(2, 1.60000038, 1) } },
			{ "NoCollisionConstraint", "HumanoidRootPartNoCollision", { Part0 = { "UpperTorso" }, Part1 = { "HumanoidRootPart" } } },
			{ "NoCollisionConstraint", "RightUpperLegNoCollision", { Part0 = { "UpperTorso" }, Part1 = { "RightUpperLeg" } } },
			{ "NoCollisionConstraint", "LeftUpperLegNoCollision", { Part0 = { "UpperTorso" }, Part1 = { "LeftUpperLeg" } } },
			{ "NoCollisionConstraint", "LeftLowerLegNoCollision", { Part0 = { "UpperTorso" }, Part1 = { "LeftLowerLeg" } } },
			{ "NoCollisionConstraint", "RightLowerLegNoCollision", { Part0 = { "UpperTorso" }, Part1 = { "RightLowerLeg" } } },
			{ "NoCollisionConstraint", "LeftLowerArmNoCollision", { Part0 = { "UpperTorso" }, Part1 = { "LeftLowerArm" } } },
			{ "NoCollisionConstraint", "RightLowerArmNoCollision", { Part0 = { "UpperTorso" }, Part1 = { "RightLowerArm" } } },
			{ "AnimationConstraint", "Waist", { Attachment0 = { "LowerTorso.WaistRigAttachment" }, Attachment1 = { "UpperTorso.WaistRigAttachment" }, IsKinematic = true, MaxForce = 0, MaxTorque = 3000 } },
			{ "BallSocketConstraint", "WaistBallSocket", { Attachment0 = { "LowerTorso.WaistRigAttachment" }, Attachment1 = { "UpperTorso.WaistRigAttachment" }, LimitsEnabled = true, UpperAngle = 20, TwistLimitsEnabled = true, TwistLowerAngle = -40, TwistUpperAngle = 20, MaxFrictionTorque = 39.1395149 } },
		} },
		{ "MeshPart", "LeftUpperLeg", { Size = V(1, 1.21660042, 0.999898911), CanCollide = false, MeshId = "https://assetdelivery.roblox.com/v1/asset/?id=7430071065", RenderFidelity = Enum.RenderFidelity.Precise }, {
			{ "WrapTarget", "LeftUpperLeg", { CageMeshId = "https://assetdelivery.roblox.com/v1/asset/?id=7430071131", CageOrigin = F(-0.00064766407, 0.0472739041, -0.00645262003, 1, 0, 0, 0, 1, 0, 0, 0, 1), ImportOrigin = F(0.500647664, 0.377009124, 0.0062533021, 1, 0, 0, 0, 1, 0, 0, 0, 1) } },
			{ "Attachment", "LeftHipRigAttachment", { CFrame = F(5.96046448e-08, 0.420782208, -1.63912773e-07, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(5.96046448e-08, 0.420782149, -1.63912773e-07) } },
			} },
			{ "Attachment", "LeftKneeRigAttachment", { CFrame = F(8.94069672e-08, -0.401102424, -4.29081496e-07, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(8.94069672e-08, -0.401102364, -4.29081496e-07) } },
			} },
			{ "Vector3Value", "OriginalSize", { Value = V(1, 1.21660042, 0.999898911) } },
			{ "NoCollisionConstraint", "RightUpperLegNoCollision", { Part0 = { "LeftUpperLeg" }, Part1 = { "RightUpperLeg" } } },
			{ "NoCollisionConstraint", "LeftFootNoCollision", { Part0 = { "LeftUpperLeg" }, Part1 = { "LeftFoot" } } },
			{ "AnimationConstraint", "LeftHip", { Attachment0 = { "LowerTorso.LeftHipRigAttachment" }, Attachment1 = { "LeftUpperLeg.LeftHipRigAttachment" }, IsKinematic = true, MaxForce = 0, MaxTorque = 3000 } },
			{ "BallSocketConstraint", "LeftHipBallSocket", { Attachment0 = { "LowerTorso.LeftHipRigAttachment" }, Attachment1 = { "LeftUpperLeg.LeftHipRigAttachment" }, LimitsEnabled = true, UpperAngle = 40, TwistLimitsEnabled = true, TwistLowerAngle = -5, TwistUpperAngle = 80, MaxFrictionTorque = 22.2042618 } },
		} },
		{ "MeshPart", "RightFoot", { Size = V(1, 0.299999237, 1), CanCollide = false, MeshId = "https://assetdelivery.roblox.com/v1/asset/?id=7430071082", RenderFidelity = Enum.RenderFidelity.Precise }, {
			{ "WrapTarget", "RightFoot", { CageMeshId = "https://assetdelivery.roblox.com/v1/asset/?id=7430071175", CageOrigin = F(0.00130337477, -0.030693531, -0.00650319457, 1, 0, 0, 0, 1, 0, 0, 0, 1), ImportOrigin = F(-0.501303375, 1.88417673, 0.0062533319, 1, 0, 0, 0, 1, 0, 0, 0, 1) } },
			{ "Attachment", "RightAnkleRigAttachment", { CFrame = F(-0, 0.101939559, 7.64477954e-05, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(-0, 0.101939559, 7.64477954e-05) } },
			} },
			{ "Attachment", "RightFootAttachment", { CFrame = F(-0.0182774365, -0.153460264, -0.0502638631, 1, 1.22464685e-16, -1.22464685e-16, -1.22464685e-16, 1, -1.22464685e-16, 1.22464685e-16, 1.22464685e-16, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(-0.0182774365, -0.153460264, -0.0502638631) } },
			} },
			{ "Vector3Value", "OriginalSize", { Value = V(1, 0.299999237, 1) } },
			{ "AnimationConstraint", "RightAnkle", { Attachment0 = { "RightLowerLeg.RightAnkleRigAttachment" }, Attachment1 = { "RightFoot.RightAnkleRigAttachment" }, IsKinematic = true, MaxForce = 0, MaxTorque = 3000 } },
			{ "BallSocketConstraint", "RightAnkleBallSocket", { Attachment0 = { "RightLowerLeg.RightAnkleRigAttachment" }, Attachment1 = { "RightFoot.RightAnkleRigAttachment" }, LimitsEnabled = true, UpperAngle = 10, TwistLimitsEnabled = true, TwistLowerAngle = -10, TwistUpperAngle = 10, MaxFrictionTorque = 24.0429726 } },
		} },
		{ "MeshPart", "RightLowerLeg", { Size = V(1, 1.19309998, 1), CanCollide = false, MeshId = "https://assetdelivery.roblox.com/v1/asset/?id=7430071105", RenderFidelity = Enum.RenderFidelity.Precise }, {
			{ "WrapTarget", "RightLowerLeg", { CageMeshId = "https://assetdelivery.roblox.com/v1/asset/?id=7430071172", CageOrigin = F(0.00129973888, -0.0855529308, -0.00650322437, 1, 0, 0, 0, 1, 0, 0, 0, 1), ImportOrigin = F(-0.501299739, 1.28998637, 0.0062533617, 1, 0, 0, 0, 1, 0, 0, 0, 1) } },
			{ "Attachment", "RightKneeRigAttachment", { CFrame = F(-0, 0.379174292, 2.5553607e-05, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(-0, 0.379174292, 2.5553607e-05) } },
			} },
			{ "Attachment", "RightAnkleRigAttachment", { CFrame = F(-0, -0.547157168, 7.62689815e-05, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(-0, -0.547157168, 7.62689815e-05) } },
			} },
			{ "Vector3Value", "OriginalSize", { Value = V(1, 1.19309998, 1) } },
			{ "AnimationConstraint", "RightKnee", { Attachment0 = { "RightUpperLeg.RightKneeRigAttachment" }, Attachment1 = { "RightLowerLeg.RightKneeRigAttachment" }, IsKinematic = true, MaxForce = 0, MaxTorque = 3000 } },
			{ "BallSocketConstraint", "RightKneeBallSocket", { Attachment0 = { "RightUpperLeg.RightKneeRigAttachment" }, Attachment1 = { "RightLowerLeg.RightKneeRigAttachment" }, LimitsEnabled = true, UpperAngle = 5, TwistLimitsEnabled = true, TwistLowerAngle = -120, TwistUpperAngle = -5, MaxFrictionTorque = 63.8612785 } },
		} },
		{ "MeshPart", "LowerTorso", { Size = V(2, 0.400100708, 1), MeshId = "https://assetdelivery.roblox.com/v1/asset/?id=7430071109", RenderFidelity = Enum.RenderFidelity.Precise }, {
			{ "WrapTarget", "LowerTorso", { CageMeshId = "https://assetdelivery.roblox.com/v1/asset/?id=7430071134", CageOrigin = F(0, -0.0171577632, -0.00650313497, 1, 0, 0, 0, 1, 0, 0, 0, 1), ImportOrigin = F(0, -0.179308683, 0.00625327229, 1, 0, 0, 0, 1, 0, 0, 0, 1) } },
			{ "Attachment", "RootRigAttachment", { CFrame = F(-1.1920929e-07, -0.199972257, -0, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(-1.1920929e-07, -0.199972257, -0) } },
			} },
			{ "Attachment", "WaistRigAttachment", { CFrame = F(-1.1920929e-07, 0.200024918, 7.64462551e-20, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(-1.1920929e-07, 0.200024918, 7.64462551e-20) } },
			} },
			{ "Attachment", "LeftHipRigAttachment", { CFrame = F(-0.500000119, -0.199972257, -0, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(-0.500000119, -0.199972257, -0) } },
			} },
			{ "Attachment", "RightHipRigAttachment", { CFrame = F(0.499999881, -0.199972257, -1.91208565e-05, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(0.499999881, -0.199972257, -1.91208565e-05) } },
			} },
			{ "Attachment", "WaistBackAttachment", { CFrame = F(-1.46413214e-07, -0.199972257, 0.50000006, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(-1.46413214e-07, -0.199972257, 0.50000006) } },
			} },
			{ "Attachment", "WaistCenterAttachment", { CFrame = F(-4.2200088e-07, -0.199972257, -1.65436123e-24, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(-4.2200088e-07, -0.199972257, -1.65436123e-24) } },
			} },
			{ "Attachment", "WaistFrontAttachment", { CFrame = F(-1.32219867e-07, -0.199972257, -0.50000006, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(-1.32219867e-07, -0.199972257, -0.50000006) } },
			} },
			{ "Vector3Value", "OriginalSize", { Value = V(2, 0.400100708, 1) } },
			{ "NoCollisionConstraint", "LeftUpperArmNoCollision", { Part0 = { "LowerTorso" }, Part1 = { "LeftUpperArm" } } },
			{ "NoCollisionConstraint", "RightUpperArmNoCollision", { Part0 = { "LowerTorso" }, Part1 = { "RightUpperArm" } } },
			{ "NoCollisionConstraint", "LeftLowerLegNoCollision", { Part0 = { "LowerTorso" }, Part1 = { "LeftLowerLeg" } } },
			{ "NoCollisionConstraint", "RightLowerLegNoCollision", { Part0 = { "LowerTorso" }, Part1 = { "RightLowerLeg" } } },
			{ "AnimationConstraint", "Root", { Attachment0 = { "HumanoidRootPart.RootRigAttachment" }, Attachment1 = { "LowerTorso.RootRigAttachment" }, IsKinematic = true, MaxForce = 0, MaxTorque = 3000 } },
		} },
		{ "MeshPart", "RightUpperLeg", { Size = V(1, 1.21660042, 0.999898911), CanCollide = false, MeshId = "https://assetdelivery.roblox.com/v1/asset/?id=7430071119", RenderFidelity = Enum.RenderFidelity.Precise }, {
			{ "WrapTarget", "RightUpperLeg", { CageMeshId = "https://assetdelivery.roblox.com/v1/asset/?id=7430071161", CageOrigin = F(0.00064766407, 0.0472739041, -0.00645262003, 1, 0, 0, 0, 1, 0, 0, 0, 1), ImportOrigin = F(-0.500647664, 0.377009124, 0.0062533021, 1, 0, 0, 0, 1, 0, 0, 0, 1) } },
			{ "Attachment", "RightHipRigAttachment", { CFrame = F(-0, 0.420782268, -6.67300628e-05, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(-0, 0.420782268, -6.67300628e-05) } },
			} },
			{ "Attachment", "RightKneeRigAttachment", { CFrame = F(-0, -0.400946498, -2.18767891e-05, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(-0, -0.400946498, -2.18767891e-05) } },
			} },
			{ "Vector3Value", "OriginalSize", { Value = V(1, 1.21660042, 0.999898911) } },
			{ "NoCollisionConstraint", "RightFootNoCollision", { Part0 = { "RightUpperLeg" }, Part1 = { "RightFoot" } } },
			{ "AnimationConstraint", "RightHip", { Attachment0 = { "LowerTorso.RightHipRigAttachment" }, Attachment1 = { "RightUpperLeg.RightHipRigAttachment" }, IsKinematic = true, MaxForce = 0, MaxTorque = 3000 } },
			{ "BallSocketConstraint", "RightHipBallSocket", { Attachment0 = { "LowerTorso.RightHipRigAttachment" }, Attachment1 = { "RightUpperLeg.RightHipRigAttachment" }, LimitsEnabled = true, UpperAngle = 40, TwistLimitsEnabled = true, TwistLowerAngle = -5, TwistUpperAngle = 80, MaxFrictionTorque = 22.2042618 } },
		} },
		{ "Humanoid", "Humanoid", { RigType = Enum.HumanoidRigType.R15, HipHeight = 2 }, {
			{ "Status", "Status", {} },
			{ "Animator", "Animator", {} },
		} },
		{ "MeshPart", "Head", { Size = V(1.19619513, 1.2029438, 1.19790912), MeshId = "https://assetdelivery.roblox.com/v1/asset/?id=123480233606534", TextureID = "https://assetdelivery.roblox.com/v1/asset/?id=111092388570647", RenderFidelity = Enum.RenderFidelity.Precise }, {
			{ "Attachment", "FaceCenterAttachment", { CFrame = F(0, -0.0939999968, 0, 1, -1.4997599e-32, 0, 1.4997599e-32, 1, -0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(0, -0.0939999968, 0) } },
			} },
			{ "Attachment", "FaceFrontAttachment", { CFrame = F(0, 0, -0.600000024, 1, -1.4997599e-32, 0, 1.4997599e-32, 1, -0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(0, 0, -0.600000024) } },
			} },
			{ "Attachment", "HairAttachment", { CFrame = F(0, 0.600000024, 0, 1, -1.4997599e-32, 0, 1.4997599e-32, 1, -0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(0, 0.600000024, 0) } },
			} },
			{ "Attachment", "HatAttachment", { CFrame = F(0, 0.600000024, 0, 1, -1.4997599e-32, 0, 1.4997599e-32, 1, -0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(0, 0.600000024, 0) } },
			} },
			{ "Attachment", "NeckRigAttachment", { CFrame = F(0, -0.586000025, 0, 1, 0, 0, 0, 1, 0, 0, 0, 1) }, {
				{ "Vector3Value", "OriginalPosition", { Value = V(0, -0.586000025, 0) } },
			} },
			{ "Vector3Value", "OriginalSize", { Value = V(1.19619513, 1.2029438, 1.19790912) } },
			{ "WrapTarget", "Head", { CageMeshId = "https://assetdelivery.roblox.com/v1/asset/?id=76523574292282", CageOrigin = F(-3.57627869e-06, 0.0353240967, 0.0122354031, 1, 0, 0, 0, 1, 0, 0, 0, 1), ImportOrigin = F(0, -2.57237291, -0.0122298598, 1, 0, 0, 0, 1, 0, 0, 0, 1) } },
			{ "FaceControls", "FaceControls", {} },
			{ "NoCollisionConstraint", "HumanoidRootPartNoCollision", { Part0 = { "Head" }, Part1 = { "HumanoidRootPart" } } },
			{ "NoCollisionConstraint", "LeftUpperArmNoCollision", { Part0 = { "Head" }, Part1 = { "LeftUpperArm" } } },
			{ "NoCollisionConstraint", "RightUpperArmNoCollision", { Part0 = { "Head" }, Part1 = { "RightUpperArm" } } },
			{ "AnimationConstraint", "Neck", { Attachment0 = { "UpperTorso.NeckRigAttachment" }, Attachment1 = { "Head.NeckRigAttachment" }, IsKinematic = true, MaxForce = 0, MaxTorque = 3000 } },
			{ "BallSocketConstraint", "NeckBallSocket", { Attachment0 = { "UpperTorso.NeckRigAttachment" }, Attachment1 = { "Head.NeckRigAttachment" }, LimitsEnabled = true, TwistLimitsEnabled = true, TwistLowerAngle = -40, TwistUpperAngle = 40, MaxFrictionTorque = 40.8765182 } },
		} },
	}
	-- (stored as read: a game script may not write a mesh's or cage's ids and fidelities, and an Attachment's CFrame write would
	-- make its rotation orthonormal again, which the rig's float32 values already are only to the last bit)
	local STORED = { MeshId = true, TextureID = true, RenderFidelity = true, CollisionFidelity = true, CageMeshId = true, CageOrigin = true, ImportOrigin = true }
	local function BuildR15()
		local Model = Create("Model")
		local Made, Links = {}, {}
		local function Build(Entry, Parent, Above)
			local X = Create(Entry[1])
			local Path = if Above then Above .. "." .. Entry[2] else Entry[2]
			X.Name = Entry[2]
			for Key, Value in Entry[3] do
				if type(Value) == "table" then
					table.insert(Links, { X, Key, Value[1] })
				elseif STORED[Key] or (Key == "CFrame" and Entry[1] == "Attachment") then
					RawSet(X, Key, Value, true)
				else
					X[Key] = Value
				end
			end
			Made[Path] = X
			for _, Kid in Entry[4] or {} do
				Build(Kid, X, Path)
			end
			R.SetParent(X, Parent)
		end
		for _, Entry in R15_BODY do
			Build(Entry, Model)
		end
		for _, Link in Links do
			Link[1][Link[2]] = Made[Link[3]]
		end
		-- (a joint's lower part where its attachments meet: Part1 = Part0 * Attachment0 * Attachment1^-1, from the root part down)
		local Root = Made.HumanoidRootPart
		Root.CFrame = CFrame.new(0, 3, 0)
		local Placed, Joints = { [Root] = true }, {}
		for _, X in Model:GetDescendants() do
			if X:IsA("AnimationConstraint") then
				table.insert(Joints, X)
			end
		end
		repeat
			local Moved = false
			for _, Joint in Joints do
				local A0, A1 = Joint.Attachment0, Joint.Attachment1
				if Placed[A0.Parent] and not Placed[A1.Parent] then
					A1.Parent.CFrame = A0.Parent.CFrame * A0.CFrame * A1.CFrame:Inverse()
					Placed[A1.Parent], Moved = true, true
				end
			end
		until not Moved
		Model.PrimaryPart = Root
		return Model
	end
	-- (built once a run, out of the DataModel, then cloned: a load copies 262 instances natively instead of making them in Luau)
	local R15Template
	local function R15Rig()
		R15Template = R15Template or BuildR15()
		local Model = R15Template:Clone()
		return Model, Model:FindFirstChildOfClass("Humanoid")
	end

	local function Usable(Player, Spawn)
		return Spawn ~= nil and Spawn:IsA("SpawnLocation") and Spawn.Enabled and Spawn:IsDescendantOf(workspace)
			and (Spawn.Neutral or (not Player.Neutral and Spawn.TeamColor == Player.TeamColor))
	end
	local function SpawnOf(Player)
		if Usable(Player, Player.RespawnLocation) then
			return Player.RespawnLocation
		end
		local Found = {}
		for _, Spawn in R.SpawnLocations() do
			if Usable(Player, Spawn) then
				table.insert(Found, Spawn)
			end
		end
		return if #Found == 0 then nil else Found[math.min(#Found, 1 + math.floor(Draw() * #Found))]
	end
	-- Each part's box across the world's axes: its lowest point
	local function SpanLow(Part)
		local Frame, Size = Part.CFrame, Part.Size
		local _, Y, _, _, _, _, R10, R11, R12 = Frame:GetComponents()
		local Half = (math.abs(R10) * Size.X + math.abs(R11) * Size.Y + math.abs(R12) * Size.Z) / 2
		return Y - Half
	end
	-- Where the character goes (measured: character_spawn.luau). The model is turned to the spawn's heading about its pivot, then
	-- moved so the lowest point of its parts is 0.01 above the spawn's top: at a random point of it, the root part within the top,
	-- when the top is larger than the root across both axes (a 2 x 2 x 1 root, with or without a leg below it, took a random point
	-- on a 6 x 6 spawn and up), for the default R15 rig when the top is over 64 square studs (the centre on 8 x 8, a point on 9 x 9
	-- and 4 x 40); else on its centre, the base its centre's height, lifted until no part that can collide is in the spawn, as
	-- Model:MoveTo lifts a model. With no spawn the point is (0, 100, 0). `DefaultR15`: the default R15 rig's rule. Not followed: a
	-- rig of loose parts 5 studs tall took the centre of a 16 x 4 spawn, unexplained.
	local function Place(Model, Spawn, DefaultR15)
		local Base, Heading, Centred, Top = Vector3.new(0, 100, 0), CFrame.identity, false, 0
		local Pivot = Model:GetPivot()
		local Root = Model.PrimaryPart
		if Spawn then
			local Look = Spawn.CFrame.LookVector
			if math.abs(Look.X) + math.abs(Look.Z) > 1e-6 then
				Heading = CFrame.lookAt(Vector3.zero, Vector3.new(Look.X, 0, Look.Z))
			end
		end
		Model:PivotTo(CFrame.new(Pivot.Position) * Heading)
		local Bottom, Lowest = math.huge, math.huge
		for _, Part in Model:GetDescendants() do
			if Part:IsA("BasePart") then
				local Low = SpanLow(Part)
				if Low < Bottom then
					Bottom = Low
				end
				if Part.CanCollide and Low < Lowest then
					Lowest = Low
				end
			end
		end
		if Bottom == math.huge then
			return
		end
		if Spawn then
			local Size, Frame = Spawn.Size, Spawn.CFrame
			local Half = if Root then Root.Size / 2 else Vector3.zero
			Top = Frame.Position.Y + Size.Y / 2
			if if DefaultR15 then Size.X * Size.Z > 64 else Size.X / 2 > Half.X and Size.Z / 2 > Half.Z then
				local Offset = Frame:VectorToWorldSpace(Vector3.new((Draw() * 2 - 1) * math.max(Size.X / 2 - Half.X, 0), 0, (Draw() * 2 - 1) * math.max(Size.Z / 2 - Half.Z, 0)))
				Base = Frame.Position + Vector3.new(Offset.X, Size.Y / 2, Offset.Z)
			else
				Base, Centred = Frame.Position, true
			end
		end
		Pivot = Model:GetPivot()
		local Rise = Base.Y + 0.01 - Bottom
		if Centred and Lowest + Rise < Top then
			Rise += Top - (Lowest + Rise)
		end
		Model:PivotTo(Pivot + Vector3.new(Base.X - Pivot.X, Rise, Base.Z - Pivot.Z))
	end

	-- Whole frames: each wait resumes in the next one
	local function Frames(Count)
		for _ = 1, Count do
			task.wait()
		end
	end

	-- The avatar's appearance put on a default rig: the description's copy (R15's scale values before it, in the order a server
	-- makes them) under the Humanoid and Body Colors after the scripts (an R6 rig's parts coloured so). Offline the avatar is a blank
	-- HumanoidDescription; its body, clothes and accessories are assets ree does not load.
	local SCALES = { { "BodyTypeScale", "BodyTypeScale" }, { "BodyProportionScale", "ProportionScale" }, { "BodyWidthScale", "WidthScale" }, { "BodyHeightScale", "HeightScale" }, { "BodyDepthScale", "DepthScale" }, { "HeadScale", "HeadScale" } }
	local function Dress(Model, Humanoid, Description, R6)
		if Humanoid then
			if not R6 then
				for _, Scale in SCALES do
					Make("NumberValue", Scale[1], Humanoid, { Value = Description[Scale[2]] })
				end
			end
			local Copy = Description:Clone()
			Copy.Name = "HumanoidDescription"
			R.SetParent(Copy, Humanoid)
		end
		local Colors = { HeadColor3 = Description.HeadColor, TorsoColor3 = Description.TorsoColor, LeftArmColor3 = Description.LeftArmColor, RightArmColor3 = Description.RightArmColor, LeftLegColor3 = Description.LeftLegColor, RightLegColor3 = Description.RightLegColor }
		Make("BodyColors", "Body Colors", Model, Colors)
		if R6 then
			for Name, Key in { Head = "HeadColor3", Torso = "TorsoColor3", ["Left Arm"] = "LeftArmColor3", ["Right Arm"] = "RightArmColor3", ["Left Leg"] = "LeftLegColor3", ["Right Leg"] = "RightLegColor3" } do
				local Part = Model:FindFirstChild(Name)
				if Part then
					Part.Color = Colors[Key]
				end
			end
		end
	end

	-- A load (Kind: "LoadCharacter", "LoadCharacterAsync", a description's, or "auto" for the engine's own)
	local function Load(Player, Kind, Description)
		local Players_ = Player.Parent
		if Players_ == nil or not Players_:IsA("Players") then
			return
		end
		local Template = StarterPlayer:FindFirstChild("StarterCharacter")
		if Template and not Template:IsA("Model") then
			Template = nil
		end
		local R6 = RawGet(StarterPlayer, "GameSettingsAvatar") == Enum.GameAvatarType.R6
		-- (the engine's own load gives way to a character a script sets meanwhile)
		local Held = Player.Character
		local Appearance = Template == nil and (Description ~= nil or (Player.CanLoadCharacterAppearance and RawGet(StarterPlayer, "LoadCharacterAppearance") ~= false))
		local Model, Humanoid
		Mute(true)
		if Template then
			Model = Template:Clone()
			Humanoid = Model and Model:FindFirstChildOfClass("Humanoid")
		elseif R6 then
			Model, Humanoid = R6Rig()
		else
			Model, Humanoid = R15Rig()
		end
		local Parts = 0
		if Model and Kind ~= "auto" then
			if Template then
				for _, Part in Model:GetDescendants() do
					if Part:IsA("BasePart") then
						Parts += 1
					end
				end
			elseif R6 then
				Parts = 7
			end
		end
		Mute(false)
		if Model == nil then
			return
		end
		if Kind ~= "auto" then
			Charge(if Template == nil and not R6 then Cost.CharacterLoadR15 else Cost.CharacterLoadBase + Parts * Cost.CharacterLoadPart)
		end
		if Appearance and not R6 then
			Frames(if Description then 1 elseif Kind == "LoadCharacterAsync" then 29 else 11)
			if Player.Parent ~= Players_ or (Kind == "auto" and Player.Character ~= Held) then
				return
			end
		end
		Mute(true)
		-- (the avatar's own body, accessories and clothing are its assets: offline the avatar is a blank description, and its body the
		-- default one)
		if Appearance and Template == nil and not R6 then
			Missing("Player", "LoadCharacter (the avatar's appearance: its body parts, accessories and clothing)")
		end
		Model.Name = Player.Name
		Model.Archivable = false
		local Avatar = if Appearance then Description or Create("HumanoidDescription") else nil
		if Humanoid then
			local Starter = Template == nil and StarterPlayer:FindFirstChild("StarterHumanoid")
			if Starter and Starter:IsA("Humanoid") then
				-- (its own values, an Animator and then the rig's Status in it)
				local Kept = Humanoid
				Humanoid = Starter:Clone()
				Humanoid.Name = "Humanoid"
				Humanoid.RigType, Humanoid.HipHeight = Kept.RigType, Kept.HipHeight
				if Humanoid:FindFirstChildOfClass("Animator") == nil then
					Make("Animator", "Animator", Humanoid)
				end
				for _, Child in Kept:GetChildren() do
					if not Child:IsA("Animator") then
						R.SetParent(Child, Humanoid)
					end
				end
				R.SetParent(Humanoid, Model)
				Kept:Destroy()
			end
			Humanoid.DisplayName = Player.DisplayName
			if Humanoid:FindFirstChildOfClass("Animator") == nil then
				Make("Animator", "Animator", Humanoid)
			end
		end
		local Scripts = StarterPlayer:FindFirstChildOfClass("StarterCharacterScripts")
		local Own = {}
		if Scripts then
			for _, Child in Scripts:GetChildren() do
				local Copy = Child:Clone()
				if Copy then
					Own[Copy.Name] = Copy
					R.SetParent(Copy, Model)
				end
			end
		end
		if Own.Health == nil then
			local Health = Make("Script", "Health", nil)
			RawSet(Health, "Source", HEALTH, true)
			R.SetParent(Health, Model)
		end
		-- (the Animate's values are its Humanoid's rig's: a StarterCharacter's R6 Humanoid gets R6's in an R15 game)
		local Rigged6 = if Humanoid then Humanoid.RigType == Enum.HumanoidRigType.R6 else R6
		if Own.Animate then
			local Animate = Own.Animate
			if not Rigged6 then
				Make("StringValue", "mood", Animate)
			end
			Make("NumberValue", "ScaleDampeningPercent", Animate, { Value = 1 })
		else
			R.SetParent(DefaultAnimate(Rigged6), Model)
		end
		if Avatar and not R6 then
			Dress(Model, Humanoid, Avatar, false)
		end
		local Spawn = SpawnOf(Player)
		Place(Model, Spawn, Template == nil and not R6)
		if Spawn and Spawn.Duration > 0 then
			local Field = Make("ForceField", "ForceField", Model)
			local Duration = Spawn.Duration
			task.delay(Duration, function()
				Mute(true)
				if Field.Parent then
					Field:Destroy()
				end
				Mute(false)
			end)
		end
		R.SpawnCharacter(Player, Model, Avatar ~= nil and not R6)
		Mute(false)
		if Avatar and R6 then
			-- (an R6 rig's appearance comes after its spawn)
			task.delay(11 / 60, function()
				if Player.Character == Model then
					Mute(true)
					Dress(Model, Humanoid, Avatar, true)
					Mute(false)
					R.FireEvent(Player, "CharacterAppearanceLoaded", Model)
				end
			end)
		end
	end

	local function Description(Value)
		if Value == nil then
			error("Argument 1 missing or nil", 0)
		elseif typeof(Value) ~= "Instance" then
			error("Unable to cast value to Object", 0)
		elseif not Value:IsA("HumanoidDescription") then
			error("Argument 1 is invalid: expected 'HumanoidDescription' instance type", 0)
		end
		return Value
	end
	for _, Name in { "LoadCharacter", "LoadCharacterAsync" } do
		Method("Player", Name, function(Self)
			Load(Self, Name)
		end)
	end
	for _, Name in { "LoadCharacterWithHumanoidDescription", "LoadCharacterWithHumanoidDescriptionAsync" } do
		Method("Player", Name, function(Self, Given)
			Load(Self, Name, Description(Given))
		end)
	end
	R.AutoLoad = function(Player)
		task.spawn(Load, Player, "auto")
	end
end

return true
