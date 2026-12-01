extends Node


enum WeaponType {
	SNOWBALL_GUN,
	ICE_SHARD,
	FROST_CANNON,
}

enum ItemType {
	MEDKIT,
	WARM_TEA,
	SNOW_CRYSTAL,
}


const WEAPONS: Dictionary = {
	WeaponType.SNOWBALL_GUN: {
		"name": "雪球枪",
		"damage": 1,
		"fire_rate": 0.18,
		"projectile_speed": 700.0,
		"projectile_size": 8.0,
		"ammo": 0,
		"pellets": 1,
	},
	WeaponType.ICE_SHARD: {
		"name": "冰霜散射",
		"damage": 1,
		"fire_rate": 0.42,
		"projectile_speed": 620.0,
		"projectile_size": 6.0,
		"ammo": 24,
		"pellets": 3,
	},
	WeaponType.FROST_CANNON: {
		"name": "霜冻炮",
		"damage": 3,
		"fire_rate": 0.75,
		"projectile_speed": 520.0,
		"projectile_size": 16.0,
		"ammo": 8,
		"pellets": 1,
	},
}

const ITEM_NAMES: Dictionary = {
	ItemType.MEDKIT: "雪绒急救包",
	ItemType.WARM_TEA: "暖心热茶",
	ItemType.SNOW_CRYSTAL: "雪晶",
}

const ITEM_TYPES: Array[int] = [
	ItemType.MEDKIT,
	ItemType.WARM_TEA,
	ItemType.SNOW_CRYSTAL,
]
