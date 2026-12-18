--!strict
-- Written by src/art/sfx.py: where each cue sits inside the one sound file.
return {
	Id = "rbxassetid://128187778587779",
	Regions = {
		xylo = NumberRange.new(0.15, 1.25),
		grab = NumberRange.new(1.4, 2.065),
		mini = NumberRange.new(2.215, 2.665),
		click = NumberRange.new(2.815, 2.895),
		hover = NumberRange.new(3.045, 3.115),
		open = NumberRange.new(3.265, 3.485),
		close = NumberRange.new(3.635, 3.815),
		boing = NumberRange.new(3.965, 4.465),
		slip = NumberRange.new(4.615, 5.165),
		fall = NumberRange.new(5.315, 6.215),
		boom = NumberRange.new(6.365, 8.965),
		whoosh = NumberRange.new(9.115, 9.615),
		zip = NumberRange.new(9.765, 9.985),
		splash = NumberRange.new(10.135, 11.035),
		rattle = NumberRange.new(11.185, 11.9976),
		burst = NumberRange.new(12.1476, 13.1276),
		shower = NumberRange.new(13.2776, 14.2855),
		win = NumberRange.new(14.4355, 16.4255),
		nope = NumberRange.new(16.5755, 17.0255),
		claps = NumberRange.new(17.1755, 18.1774),
		tick = NumberRange.new(18.3274, 18.3774),
	} :: { [string]: NumberRange },
}
