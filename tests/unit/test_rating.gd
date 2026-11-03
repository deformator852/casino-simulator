extends TestCase
## What stars bring: a prize once, perks while they hold, the weekly millionaire.


func test_a_star_pays_once() -> void:
	check_eq(Rating.reward(1, 2), Rating.REWARD[2], "the first star")
	check_eq(Rating.reward(1, 3), Rating.REWARD[2] + Rating.REWARD[3], "two at once")
	check_eq(Rating.reward(3, 3), 0, "won back, already paid")
	check_eq(Rating.reward(3, 2), 0, "going down pays nothing")


func test_every_star_has_a_prize_and_perks() -> void:
	Lang.setup()
	for s in range(2, Rating.MAX_STARS + 1):
		check(Rating.REWARD.has(s), "prize of star %d" % s)
		check(not (Rating.PERKS[s] as Array).is_empty(), "perks of star %d" % s)
		for p: Array in Rating.PERKS[s]:
			var text := String(TranslationServer.translate(p[1]))
			check(text != p[1], "%s is translated" % p[1])
			check(not text.contains("+"), "%s has no figures" % p[1])
			check(UiSkin.LINE_ICONS.has(p[0]), "icon %s exists" % p[0])
	check_eq(Rating.perks_up_to(1).size(), 0, "one star brings nothing")
	check_eq(Rating.perks_up_to(3, 3), Rating.PERKS[3], "from a star")


func test_full_wallets_from_three_stars() -> void:
	check_eq(Rating.wallet_for(100, "tourist", 2), 100, "two stars")
	check_eq(Rating.wallet_for(100, "tourist", 3), 130, "three stars")
	check_eq(Rating.wallet_for(100, "cheater", 5), 100, "not for cheaters")
	check_eq(Rating.wallet_for(100, "high_roller", 5), 100, "not for those who bring their own")


func test_the_millionaire_comes_by_the_weeks_end() -> void:
	check(Rating.millionaire_due(Main.WEEK_DAYS, 0.999), "the last day at the latest")
	check(not Rating.millionaire_due(1, 0.5), "not sure on the first day")
	check(Rating.millionaire_due(1, 0.1), "may come on the first day")
	check(Visitor.KINDS.has("millionaire"), "he is a kind of guest")
	check(Outfits.PALETTES.has("millionaire"), "he has his clothes")
