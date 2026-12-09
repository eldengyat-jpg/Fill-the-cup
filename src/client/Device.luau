-- Which match layout to use: "mobile" (touch first: phones and tablets) or "pc" (mouse and keyboard,
-- or a console pad). A laptop with a touch screen still counts as pc.
-- Studio test hook: set the LocalPlayer attribute ForceDevice to "mobile" or "pc".
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Device = {}

function Device.kind(): string
	local forced = Players.LocalPlayer:GetAttribute("ForceDevice")
	if forced == "mobile" or forced == "pc" then
		return forced
	end
	if UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled and not UserInputService.MouseEnabled then
		return "mobile"
	end
	-- Some phones report a keyboard: a touch screen under 500 px tall, or touch as the last input, is a phone.
	local cam = workspace.CurrentCamera
	if UserInputService.TouchEnabled and ((cam and cam.ViewportSize.Y < 500) or UserInputService:GetLastInputType() == Enum.UserInputType.Touch) then
		return "mobile"
	end
	return "pc"
end

return Device
