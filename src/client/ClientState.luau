--!strict
-- Latest server snapshot + change listeners. The client only renders what the server sends.
local latest: { [string]: any }? = nil
local listeners: { ({ [string]: any }) -> () } = {}

local M = {}

function M.get(): { [string]: any }?
	return latest
end

function M.set(snap: { [string]: any })
	latest = snap
	for _, fn in listeners do
		fn(snap)
	end
end

function M.onChanged(fn: ({ [string]: any }) -> ())
	table.insert(listeners, fn)
	if latest then
		fn(latest)
	end
end

return M
