-- All tuning for Pour or Lose! in one place. Change a value here, nothing else.
return {
	BOTTLE = 100, -- juice per bottle and glass capacity
	POUR_RATE = 20, -- units per second while Pour is held
	POUR_BACK_RATE = 10, -- units per second back into the bottle while Pour Back is held (owner: half speed)
	WIN_TARGET = 5, -- first to this many round wins
	FORCE_TUTORIAL = false, -- Studio preview only: show the new-player tutorial to everyone. Keep false to ship.
	CHOOSE_TIME = 9, -- seconds to pour and lock (owner 2026-12-07: 9 s, room to pour back)
	LAST_CALL_TIME = 3, -- choose time when the other bottle is empty
	LOCK_GRACE = 0.35, -- seconds a lock may arrive after the deadline (ping)
	READY_TIME = 1.2,
	SUSPENSE_TIME = 1.2, -- drum-roll beat before the reveal fills start (client waits this first)
	REVEAL_TIME = 3.4, -- SUSPENSE_TIME + 2.2 s of client reveal beats
	QUICK_REVEAL_FROM = 3, -- from this round's reveal on the drum roll is cut to QUICK_SUSPENSE; the match-deciding reveal keeps it
	QUICK_SUSPENSE = 0.3,
	REFILL_TIME = 1.2,
	RESULTS_TIME = 10, -- rematch window
	ROUND_CAP = 25, -- no-contest after this many rounds
	ZERO_LIMIT = 3, -- consecutive 0-0 rounds end with no payout
	IDLE_LIMIT = 2, -- consecutive rounds where both players never touched Pour

	-- Match prize, rolled before a human match starts (owner 2026-12-07). Earned free; never bought or boosted
	-- with Robux, so it stays outside paid-random-item rules. Odds are shown in the roll panel.
	PRIZES = {
		{ coins = 100, weight = 45, name = "Sack of Coins", rarity = "COMMON" },
		{ coins = 200, weight = 28, name = "Bag of Cash", rarity = "UNCOMMON" },
		{ coins = 350, weight = 16, name = "Treasure Chest", rarity = "RARE" },
		{ coins = 500, weight = 8, name = "Gold Bars", rarity = "EPIC" },
		{ coins = 1000, weight = 3, name = "Golden Crown", rarity = "LEGENDARY" },
	},
	-- Daily wheel: one free spin per UTC day (2026-12-08). Slices in clockwise order from the top.
	-- weight = the real % chance, shown on the wheel; must add up to exactly 100 (ShopService checks).
	-- Free only, never sold or boosted with Robux, so it stays outside paid-random-item rules.
	-- chair: grants that skin; if already owned it pays dupeCoins instead.
	WHEEL = {
		{ chair = "cloud", weight = 0.5, dupeCoins = 1500 },
		{ coins = 25, weight = 30 },
		{ coins = 150, weight = 8 },
		{ coins = 50, weight = 25 },
		{ coins = 500, weight = 2 },
		{ coins = 75, weight = 18 },
		{ coins = 250, weight = 4.5 },
		{ coins = 100, weight = 12 },
	},
	PRIZE_ROLL_TIME = 4.2, -- Ready phase of a human match: the prize roll plays here
	QUIT_MIN_ROUNDS = 3, -- settled rounds before a quitter pays the stayer (stops 2-account farming)
	STREAK_SAVER_MIN = 2, -- lost streaks this long or longer get the save offer
	BOT_WIN_COINS = 10,
	BOT_DAILY_CAP = 100,
	DAILY_WIN_BONUS = 50, -- first win of each UTC day (bot or human) pays this on top
	QUIT_COINS = 40, -- to the player left at the table, if leading
	GROUP_ID = 0, -- set to the Roblox group id to turn on the group gift
	GROUP_COINS = 250, -- owner 2026-12-08: coins only (no Bottlecap chair), same as the POUR250 code

	SOLO_NUDGE = 8, -- seconds alone at a table before PLAY BOT / INVITE is pointed out
	FIRST_BOT_AFTER = 15, -- first-time player alone this long: the practice bot starts by itself
	SOLO_TIMEOUT = 120, -- seconds alone at a table before the seat is freed
	INVITE_HOLD = 60, -- after INVITE, Quick Play keeps strangers off your table this long

	-- Badge ids from Creator Dashboard > Badges. 0 = not created: never awarded.
	-- Human matches only (bot wins never count), like streaks.
	BADGES = {
		welcome = 0, -- joined the game
		firstWin = 0, -- won a match against a player
		flawless = 0, -- won 5-0
		streak3 = 0,
		streak5 = 0,
		streak10 = 0,
		legendary = 0, -- won the LEGENDARY prize
	},

	-- Feature switches. Products stay off until their IDs are entered and tested.
	FEATURES = {
		perfectPour = true, -- false = nobody can arm it; owned charges are kept
		juiceSteal = true,
		trollScare = true, -- TROLL BOO! jumpscare (owner turned it on 2026-12-08); false hides the card
	},
	-- TROLL look and sound. Free Creator Store audio; flash and scare are ProSoundEffects, popSound is a
	-- community upload (DailySoundsFX), to swap for a licensed pop later.
	TROLL = {
		goofyTime = 18, -- seconds the giant head lasts (undone early on sitting at a table)
		headScale = 3.5, -- head size while goofy (normal is 1)
		flashSound = 9113024908, -- 35mm Camera Flash 1 (ProSoundEffects)
		popSound = 106984966606682, -- Cartoon Pop (DailySoundsFX): low when the head grows, high when it shrinks
		scareSound = 9116302323, -- short lion roar (ProSoundEffects); backup 9113438543 bike horn (0.8 s); 0 = silent
		scareSpeed = 1.25, -- PlaybackSpeed of the scare sound (1.25: ~1.2 s, more cartoonish)
		scareImage = "rbxassetid://74123846823408", -- icons2/troll_boo_fullscreen.png ("" = a big "BOO!" text)
		-- icons2/troll_flash.png, troll_giant_head.png, troll_boo_icon.png ("" = TROLL tile icon)
		icons = { flash = "rbxassetid://128698070358277", goofy = "rbxassetid://79451354880341", scare = "rbxassetid://101512905765431" },
	},
	-- Owner-only admin panel (AdminService): Roblox UserIds, never usernames. Studio play-tests are always admin too.
	ADMIN_IDS = { 9186033518 }, -- Squidgammer22 (owner, confirmed 2026-12-08 via Command Central)
	-- Developer Product ids. 0 = not created yet: the buy prompt stays hidden.
	PRODUCTS = {
		perfectPour = 3741858710, -- 39 Robux, one charge
		juiceSteal = 3741858768, -- 49 Robux, one Cup Steal charge (takes the rival's whole cup)
		streakSaver = 3741858783, -- 29 Robux, restores the win streak you just lost
		troll = 3741858801, -- 19 Robux, one TROLL on another lobby player (0 = TROLL is off, PAY reads SOON)
	},
}
