local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")

local Storage = {}
Storage.__index = Storage

function Storage.localAdapter()
	local records = {}
	return function(key, transform)
		-- Round-trip the payload so tests exercise serialization and never share live tables.
		local value = records[key] and HttpService:JSONDecode(records[key]) or nil
		local nextValue = transform(value)
		if nextValue == nil then return nil end
		records[key] = HttpService:JSONEncode(nextValue)
		return HttpService:JSONDecode(records[key])
	end
end

function Storage.cloudAdapter(scope)
	return function(key, transform, userId)
		local store = DataStoreService:GetDataStore("LogisticsCompanies", scope or "global")
		return store:UpdateAsync(key, function(value)
			local nextValue = transform(value)
			if nextValue ~= nil then return nextValue, {userId} end
			return nil
		end)
	end
end

function Storage.new(update, settings)
	return setmetatable({
		update = update,
		settings = settings,
		clock = settings.clock or os.time,
	}, Storage)
end

function Storage:_request(userId, transform)
	local key = "User_" .. userId
	for attempt = 1, self.settings.attempts do
		local ok, result = pcall(self.update, key, transform, userId)
		if ok then return result, nil end
		if attempt < self.settings.attempts then
			task.wait(self.settings.retryDelay * 2^(attempt - 1))
		else
			warn("Company storage request failed", result)
		end
	end
	return nil, "unavailable"
end

function Storage:load(userId, create, validate, migrate)
	local token = HttpService:GenerateGUID(false)
	local rejection
	local result, err = self:_request(userId, function(record)
		rejection = nil
		if record == nil then
			record = {data = create()}
		elseif type(record) ~= "table" or not validate(record.data)
			or (record.token ~= nil and (type(record.token) ~= "string" or type(record.expires) ~= "number"
				or record.expires ~= record.expires or math.abs(record.expires) == math.huge)) then
			rejection = "invalid"
			return nil
		end
		local now = self.clock()
		if record.token and record.token ~= token and record.expires > now then
			rejection = "busy"
			return nil
		end
		-- Initialize optional fields atomically with the lease, including on legacy records.
		if migrate then migrate(record.data) end
		return {token = token, expires = now + self.settings.leaseSeconds, data = record.data}
	end)
	if not result then return nil, nil, err or rejection or "unavailable" end
	return result.data, {userId = userId, token = token, expires = result.expires}
end

function Storage:save(session, data, release)
	local operation = HttpService:GenerateGUID(false)
	local result, err = self:_request(session.userId, function(record)
		if type(record) ~= "table" then return nil end
		-- A timed-out write can have committed. A retry must recognize that same write.
		if record.operation == operation then return record end
		local now = self.clock()
		if record.token ~= session.token or record.expires <= now then return nil end
		return {
			token = if release then nil else session.token,
			expires = if release then nil else now + self.settings.leaseSeconds,
			operation = operation,
			data = data,
		}
	end)
	if not result then return false, err or "lost" end
	session.expires = result.expires
	return true
end

return Storage
