-- which bindings a new one covers (the top of them gets a Cancel) on a client, by key, type, player action, string and priority
local CAS = game:GetService("ContextActionService")
if not game:GetService("RunService"):IsClient() then
	print("a server binds nothing")
	return
end
local K, K2, K3 = Enum.KeyCode.F1, Enum.KeyCode.F2, Enum.KeyCode.F3
local Mouse = Enum.UserInputType
local Order = {}
local function Handler(Tag)
	return function(Name, State)
		local Info = CAS:GetBoundActionInfo(Name)
		table.insert(Order, `{Tag} {State.Name}{if next(Info) then "" else " (gone)"}`)
		return Enum.ContextActionResult.Sink
	end
end
local Count = 0
-- each step: { name, priority or false, inputs... }, "-name" unbinds
local function Case(Label, Steps)
	CAS:UnbindAllActions()
	table.clear(Order)
	local Parts = {}
	for _, Step in Steps do
		if type(Step) == "string" then
			CAS:UnbindAction(string.sub(Step, 2))
			table.insert(Parts, `{Step}: [{table.concat(Order, ", ")}]`)
		else
			Count += 1
			local Name, Priority = Step[1], Step[2]
			local Inputs = {}
			for Index = 3, #Step do
				table.insert(Inputs, Step[Index])
			end
			if Priority then
				CAS:BindActionAtPriority(Name, Handler(Name .. Count), false, Priority, table.unpack(Inputs))
			else
				CAS:BindAction(Name, Handler(Name .. Count), false, table.unpack(Inputs))
			end
			table.insert(Parts, `{Name}{Count}: [{table.concat(Order, ", ")}]`)
		end
		table.clear(Order)
	end
	print(`{Label} | {table.concat(Parts, "  ")}`)
	Count = 0
end
Case("same key", { { "A", false, K }, { "B", false, K } })
Case("other key", { { "A", false, K }, { "B", false, K2 } })
Case("lower priority", { { "A", 3000, K }, { "B", false, K } })
Case("higher priority", { { "A", 1000, K }, { "B", false, K } })
Case("equal by priority", { { "A", 2000, K }, { "B", 2000, K } })
Case("three", { { "A", false, K }, { "B", false, K }, { "C", false, K } })
Case("three, middle priority", { { "A", 1000, K }, { "B", 3000, K }, { "C", 2000, K } })
Case("three, lowest priority", { { "A", 2000, K }, { "B", 3000, K }, { "C", 1000, K } })
Case("three, highest", { { "A", 2000, K }, { "B", 3000, K }, { "C", 4000, K } })
Case("one of two keys", { { "A", false, K, K2 }, { "B", false, K } })
Case("one of two keys, second", { { "A", false, K, K2 }, { "B", false, K2 } })
Case("one of two new keys", { { "A", false, K }, { "B", false, K2, K } })
Case("both keys", { { "A", false, K, K2 }, { "B", false, K, K2 } })
Case("both keys, swapped", { { "A", false, K, K2 }, { "B", false, K2, K } })
Case("one over two", { { "A", false, K }, { "B", false, K2 }, { "C", false, K, K2 } })
Case("one over two, swapped", { { "A", false, K }, { "B", false, K2 }, { "C", false, K2, K } })
Case("three keys over three", { { "A", false, K }, { "B", false, K2 }, { "C", false, K3 }, { "D", false, K2, K3, K } })
Case("two over two stacks", { { "A", false, K }, { "A2", false, K }, { "B", false, K2 }, { "B2", false, K2 }, { "C", false, K, K2 } })
Case("key twice", { { "A", false, K, K }, { "B", false, K, K } })
Case("key twice, new", { { "A", false, K }, { "B", false, K, K } })
Case("no inputs", { { "A", false }, { "B", false } })
Case("no inputs over a key", { { "A", false, K }, { "B", false } })
Case("a key over no inputs", { { "A", false }, { "B", false, K } })
Case("types", { { "A", false, Mouse.MouseButton1 }, { "B", false, Mouse.MouseButton1 } })
Case("types apart", { { "A", false, Mouse.MouseButton1 }, { "B", false, Mouse.MouseButton2 } })
Case("a key over its type", { { "A", false, Mouse.Keyboard }, { "B", false, K } })
Case("a type over a key", { { "A", false, K }, { "B", false, Mouse.Keyboard } })
Case("mouse key over type", { { "A", false, Mouse.MouseButton1 }, { "B", false, Enum.KeyCode.MouseLeftButton } })
Case("gamepad key over type", { { "A", false, Mouse.Gamepad1 }, { "B", false, Enum.KeyCode.ButtonA } })
Case("strings", { { "A", false, "x" }, { "B", false, "x" } })
Case("the case of strings", { { "A", false, "x" }, { "B", false, "X" } })
Case("string over key", { { "A", false, Enum.KeyCode.X }, { "B", false, "x" } })
Case("key over string", { { "A", false, "X" }, { "B", false, Enum.KeyCode.X } })
Case("player action", { { "A", false, Enum.PlayerActions.CharacterJump }, { "B", false, Enum.PlayerActions.CharacterJump } })
Case("player action, key", { { "A", false, Enum.PlayerActions.CharacterJump }, { "B", false, Enum.KeyCode.Space } })
Case("None key", { { "A", false, Enum.KeyCode.None }, { "B", false, Enum.KeyCode.Unknown } })
Case("None type", { { "A", false, Mouse.None }, { "B", false, Mouse.None } })
Case("None type and key", { { "A", false, Mouse.None }, { "B", false, Enum.KeyCode.None } })
Case("rebind same key", { { "A", false, K }, { "A", false, K } })
Case("rebind other key", { { "A", false, K }, { "A", false, K2 } })
Case("rebind to no key", { { "A", false, K }, { "A", false } })
Case("rebind two keys", { { "A", false, K, K2 }, { "A", false, K2, K3 } })
Case("rebind both keys", { { "A", false, K, K2 }, { "A", false, K, K2 } })
Case("rebind with one above", { { "A", false, K }, { "B", false, K }, { "A", false, K } })
Case("rebind with one above, then", { { "A", false, K }, { "B", false, K }, { "A", false, K }, { "B", false, K } })
Case("rebind with one above, other key", { { "A", false, K }, { "B", false, K }, { "A", false, K2 } })
Case("rebind with one below", { { "A", false, K }, { "B", false, K }, { "B", false, K } })
Case("rebind lower", { { "A", false, K }, { "B", false, K }, { "B", 1000, K } })
Case("rebind higher", { { "A", false, K }, { "B", false, K }, { "A", 3000, K } })
Case("unbind the top", { { "A", false, K }, { "B", false, K }, "-B" })
Case("unbind the lower", { { "A", false, K }, { "B", false, K }, "-A" })
Case("unbind none", { { "A", false, K }, "-Z" })
Case("after an unbind", { { "A", false, K }, { "B", false, K }, "-B", { "C", false, K } })
Case("after both", { { "A", false, K }, { "B", false, K }, "-B", "-A", { "C", false, K } })
Case("unbind rebind", { { "A", false, K }, "-A", { "A", false, K }, { "B", false, K } })
CAS:UnbindAllActions()
-- every pair of inputs
local Inputs = {}
local function Add(Item)
	table.insert(Inputs, Item)
end
for _, Name in { "F1", "Space", "W", "A", "S", "D", "Up", "Down", "Left", "Right", "E", "LeftShift", "Tab", "Return", "ButtonA", "ButtonR2", "ButtonSelect", "DPadUp", "Thumbstick1", "Thumbstick2", "MouseLeftButton", "MouseRightButton", "MouseMiddleButton", "MouseWheel", "MouseBackButton", "MouseNoButton", "MouseX", "MouseY", "None", "World0", "Menu", "Touch", "Thumbstick1Up", "Menu", "MouseDelta", "MousePosition" } do
	local Ok, Item = pcall(function()
		return Enum.KeyCode[Name]
	end)
	if Ok then
		Add(Item)
	end
end
for _, Item in Enum.UserInputType:GetEnumItems() do
	Add(Item)
end
for _, Item in Enum.PlayerActions:GetEnumItems() do
	Add(Item)
end
for _, Text in { "x", "X", "F1", "Space", " ", "Keyboard", "5", "" } do
	Add(Text)
end
local function Label(Item)
	return if type(Item) == "string" then `"{Item}"` else (string.gsub(tostring(Item), "^Enum%.", ""))
end
for _, Bound in Inputs do
	local Covered = {}
	for _, New in Inputs do
		CAS:UnbindAllActions()
		local Got = 0
		CAS:BindAction("A", function()
			Got += 1
		end, false, Bound)
		CAS:BindAction("B", function() end, false, New)
		if Got > 0 then
			table.insert(Covered, Label(New) .. (if Got > 1 then "*" .. Got else ""))
		end
	end
	print(`{Label(Bound)} <- {table.concat(Covered, " ")}`)
end
CAS:UnbindAllActions()
-- several bound keys of one type

local function Tagged(Tag)
	return function()
		table.insert(Order, Tag)
	end
end
local function Types(Name, Binds, New)
	CAS:UnbindAllActions()
	for Index, Bind in Binds do
		CAS:BindAction(`A{Index}`, Tagged(`A{Index}`), false, table.unpack(Bind))
	end
	table.clear(Order)
	CAS:BindAction("B", Tagged("B"), false, table.unpack(New))
	print(`{Name} | {table.concat(Order, " ")}`)
end
local F1, F2, Keyboard, MB1 = Enum.KeyCode.F1, Enum.KeyCode.F2, Enum.UserInputType.Keyboard, Enum.UserInputType.MouseButton1
Types("two keys, Keyboard over", { { F1 }, { F2 } }, { Keyboard })
Types("key, type, key over", { { F1 }, { Keyboard } }, { F1 })
Types("type, key, key over", { { Keyboard }, { F1 } }, { F1 })
Types("type, key, type over", { { Keyboard }, { F1 } }, { Keyboard })
Types("key, type, type over", { { F1 }, { Keyboard } }, { Keyboard })
Types("key, mouse, Keyboard over", { { F1 }, { MB1 } }, { Keyboard })
Types("type, other key, key over", { { Keyboard }, { F2 } }, { F1 })
Types("key and type in one", { { F1, Keyboard } }, { F1 })
Types("key and type in one, both over", { { F1, Keyboard } }, { F1, Keyboard })
Types("jump, Space, Space over", { { Enum.PlayerActions.CharacterJump }, { Enum.KeyCode.Space } }, { Enum.KeyCode.Space })
Types("Space, jump, Space over", { { Enum.KeyCode.Space }, { Enum.PlayerActions.CharacterJump } }, { Enum.KeyCode.Space })
Types("empty inputs", { {}, {} }, {})
CAS:UnbindAllActions()
-- every KeyCode: which types and player actions it covers
local Groups = { Enum.UserInputType.Keyboard, Enum.UserInputType.Gamepad1, Enum.UserInputType.MouseButton1, Enum.UserInputType.Touch, Enum.UserInputType.MouseMovement }
for _, Action in Enum.PlayerActions:GetEnumItems() do
	table.insert(Groups, Action)
end
for _, Group in Groups do
	local Names = {}
	for _, Key in Enum.KeyCode:GetEnumItems() do
		CAS:UnbindAllActions()
		local Got = 0
		CAS:BindAction("A", function()
			Got += 1
		end, false, Group)
		CAS:BindAction("B", function() end, false, Key)
		if Got > 0 then
			table.insert(Names, Key.Name)
		end
	end
	print(`{Group} {#Names} | {if #Names > 120 then "" else table.concat(Names, " ")}`)
end
CAS:UnbindAllActions()
