--!strict
-- Training pools share the same air chain, spring and input as open aqueducts.
local Water = require(script.Parent:WaitForChild("HydroWater"))
return { tags = { "TrainingPool" }, attach = Water.attach, step = Water.step }
