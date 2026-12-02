-- Each change carries the PH frame, the body ID and the exact binary64 values
-- of the groups that changed. An omitted body keeps its last published state.
local function bodyHistory(write)
	local encoding = game:GetService("EncodingService")
	local blocks, bytes, changes = 0, 0, 0
	local fragments, previous, bodies = {}, {}, {}
	local phSamples, lastFrame = 0, -1
	local function flush()
		if bytes == 0 then return end
		blocks += 1
		local original = buffer.fromstring(table.concat(fragments))
		local packed = encoding:CompressBuffer(original, Enum.CompressionAlgorithm.Zstd, 3)
		local text = buffer.tostring(encoding:Base64Encode(packed))
		local pages = math.ceil(#text / 7000)
		for p = 1, pages do
			write(string.format("PH-OBJECTS %d %d %d %s", blocks, p, pages, string.sub(text, 7000 * (p - 1) + 1, 7000 * p)))
		end
		table.clear(fragments)
		bytes = 0
	end
	local function append(frame, id, mask, data)
		local record = string.pack("<I4I4B", frame, id, mask) .. data
		table.insert(fragments, record)
		bytes += #record
		changes += 1
		if bytes >= 65536 then flush() end
	end
	local function track(id, body)
		bodies[id] = body
	end
	local function sample(frame)
		assert(frame == lastFrame + 1, "nonconsecutive body sample")
		phSamples += 1
		lastFrame = frame
		for id, body in ipairs(bodies) do
			local old = previous[id]
			if not body:IsDescendantOf(workspace) then
				if old ~= false then append(frame, id, 0, "") end
				previous[id] = false
				continue
			end
			local x,y,z,r00,r01,r02,r10,r11,r12,r20,r21,r22 = body.CFrame:GetComponents()
			local v, w = body.AssemblyLinearVelocity, body.AssemblyAngularVelocity
			local p = string.pack("<ddd", x,y,z)
			local r = string.pack("<ddddddddd", r00,r01,r02,r10,r11,r12,r20,r21,r22)
			local linear = string.pack("<ddd", v.X,v.Y,v.Z)
			local angular = string.pack("<ddd", w.X,w.Y,w.Z)
			local anchored = body.Anchored
			if old and old[1] == p and old[2] == r and old[3] == linear and old[4] == angular and old[5] == anchored then continue end
			local flags = if anchored then 48 else 16
			local data = ""
			if not old or old[1] ~= p then flags += 1; data ..= p end
			if not old or old[2] ~= r then flags += 2; data ..= r end
			if not old or old[3] ~= linear then flags += 4; data ..= linear end
			if not old or old[4] ~= angular then flags += 8; data ..= angular end
			previous[id] = {p, r, linear, angular, anchored}
			append(frame, id, flags, data)
		end
	end
	local function finish()
		flush()
		return { version = 1, samplePhase = "PH trace", parts = #bodies, samples = phSamples, blocks = blocks, changes = changes }
	end
	return { track = track, sample = sample, finish = finish }
end
