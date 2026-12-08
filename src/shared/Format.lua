local Format = {}

local SUFFIXES = { "", "K", "M", "B", "T", "Qa", "Qi" }

-- 1234567 -> "$1.2M"
function Format.Money(n: number): string
	n = math.floor(n)
	if n < 1000 then
		return "$" .. tostring(n)
	end
	local value = n
	local i = 1
	while value >= 1000 and i < #SUFFIXES do
		value /= 1000
		i += 1
	end
	local text = string.format("$%.1f%s", value, SUFFIXES[i])
	text = string.gsub(text, "%.0(%a)", "%1")
	return text
end

function Format.Multiplier(m: number): string
	local text = string.format("x%.1f", m)
	text = string.gsub(text, "%.0$", "")
	return text
end

return Format
