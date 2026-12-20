class_name Relics
extends RefCounted
## Relics: passive treasures picked at the shrine after each level.
## They stack, and combining them is where build choices come from.
## Every relic is lost when the hero dies.

const ALL := {
	"ember_edge": {"name": "Ember Edge", "text": "Sword deals 25% more damage."},
	"moth_charm": {"name": "Moth-Wing Charm", "text": "Dodge roll recharges 35% faster."},
	"soaked_wick": {"name": "Oil-Soaked Wick", "text": "Your lantern burns 40% slower."},
	"warden_ward": {"name": "Gravewarden's Ward", "text": "+25 max health, and heal 25 now."},
	"hexbreaker": {"name": "Hexbreaker Shield", "text": "Shield bash recharges 40% faster and stuns longer."},
	"spite_lantern": {"name": "Lantern of Spite", "text": "Enemies in your light take double the light bonus."},
	"leech_moss": {"name": "Leech Moss", "text": "Heal 3 health for every monster you defeat."},
	"tonic_pouch": {"name": "Pouch of Tonics", "text": "+2 healing potions right now."},
}


## Three different relics the hero does not have yet (or repeats if few remain).
static func offer(rng: RandomNumberGenerator, owned: Array) -> Array:
	var pool := ALL.keys().filter(func(k): return k not in owned or k == "tonic_pouch")
	var picks := []
	while picks.size() < 3 and pool.size() > 0:
		var k: String = pool[rng.randi() % pool.size()]
		pool.erase(k)
		picks.append(k)
	return picks


static func apply(hero: Node, id: String) -> void:
	hero.relics.append(id)
	match id:
		"ember_edge":
			hero.damage_mult += 0.25
		"moth_charm":
			hero.dodge_cd_mult *= 0.65
		"soaked_wick":
			hero.light_drain_mult *= 0.6
		"warden_ward":
			hero.max_hp += 25
			hero.hp = mini(hero.max_hp, hero.hp + 25)
		"hexbreaker":
			hero.bash_cd_mult *= 0.6
			hero.stun_bonus += 0.6
		"spite_lantern":
			hero.light_bonus_mult *= 2.0
		"leech_moss":
			hero.heal_on_kill += 3
		"tonic_pouch":
			hero.potions += 2
