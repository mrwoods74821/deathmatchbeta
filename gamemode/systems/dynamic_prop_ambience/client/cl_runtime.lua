--		Made with love~ By Uma and this weird thing called chatgpt idk
--		Real programmers are probably gonna vomit looking at this code lol

-- Shared between server and client
local TREE_MODELS = {
    "models/props_foliage/tree_",
    "models/props_foliage/oak_",
}

local OTHER_PROPS = {
	["tree"] = {
	   sounds = {
		"dynamic_prop_sounds/tree_leaves-01.ogg",
		"dynamic_prop_sounds/tree_leaves-02.ogg",
		"dynamic_prop_sounds/tree_leaves-03.ogg",
		"dynamic_prop_sounds/tree_leaves-04.ogg",
		"dynamic_prop_sounds/tree_creak-01.ogg",
		"dynamic_prop_sounds/tree_creak-02.ogg",
		"dynamic_prop_sounds/tree_creak-03.ogg",
		"dynamic_prop_sounds/tree_creak-04.ogg",
		"dynamic_prop_sounds/tree_creak-05.ogg",
		"dynamic_prop_sounds/tree_creak-06.ogg",
		"dynamic_prop_sounds/tree_creak-07.ogg",
		"dynamic_prop_sounds/tree_creak-08.ogg",
		"dynamic_prop_sounds/tree_creak-09.ogg",
		"dynamic_prop_sounds/tree_creak-10.ogg",
		"dynamic_prop_sounds/tree_creak-11.ogg",
		"dynamic_prop_sounds/tree_creak-12.ogg",
		"dynamic_prop_sounds/tree_creak-13.ogg",
		"dynamic_prop_sounds/tree_creak-14.ogg",
		"dynamic_prop_sounds/treewind1.ogg",
		"dynamic_prop_sounds/treewind2.ogg",
		"dynamic_prop_sounds/treewind3.ogg",
		"dynamic_prop_sounds/treewind4.ogg",
		},
	},
    ["headcrabcannister"] = {
        sounds = {
            "ambient/levels/canals/headcrab_canister_ambient1.wav",
            "ambient/levels/canals/headcrab_canister_ambient2.wav",
            "ambient/levels/canals/headcrab_canister_ambient3.wav",
            "ambient/levels/canals/headcrab_canister_ambient4.wav",
            "ambient/levels/canals/headcrab_canister_ambient5.wav",
        },
	},
    ["acunit"] = {
        sounds = {
            "dynamic_prop_sounds/air_conditioner-01.ogg",
            "dynamic_prop_sounds/air_conditioner-02.ogg",
            "dynamic_prop_sounds/air_conditioner-03.ogg",
        },
    },
    ["harddrive"] = {
        sounds = {
            "dynamic_prop_sounds/computer_idle-01.ogg",
            "dynamic_prop_sounds/computer_idle-02.ogg",
            "dynamic_prop_sounds/computer_idle-03.ogg",
        },
    },
    ["computer"] = {
        sounds = {
            "dynamic_prop_sounds/computer_idle-01.ogg",
            "dynamic_prop_sounds/computer_idle-02.ogg",
            "dynamic_prop_sounds/computer_idle-03.ogg",
        },
    },
    ["monitor"] = {
        sounds = {
            "dynamic_prop_sounds/computer_idle-01.ogg",
            "dynamic_prop_sounds/computer_idle-02.ogg",
            "dynamic_prop_sounds/computer_idle-03.ogg",
        },
    },
    ["vent"] = {
        sounds = {
            "dynamic_prop_sounds/vent-01.ogg",
            "dynamic_prop_sounds/vent-02.ogg",
			"dynamic_prop_sounds/vent-03.ogg",
			"dynamic_prop_sounds/vent-04.ogg",
			"dynamic_prop_sounds/vent-05.ogg",
			"dynamic_prop_sounds/shaft_noise-01.ogg",
			"dynamic_prop_sounds/shaft_noise-02.ogg",
			"dynamic_prop_sounds/shaft_noise-03.ogg",
			"dynamic_prop_sounds/shaft_noise-04.ogg",
			"dynamic_prop_sounds/shaft_noise-05.ogg",
			"dynamic_prop_sounds/shaft_noise-06.ogg",
			"dynamic_prop_sounds/shaft_rattle-01.ogg",
			"dynamic_prop_sounds/shaft_rattle-02.ogg",
			"dynamic_prop_sounds/shaft_rattle-03.ogg",
			"dynamic_prop_sounds/shaft_rattle-04.ogg",
			"dynamic_prop_sounds/shaft_rattle-05.ogg",
			"dynamic_prop_sounds/shaft_rattle-06.ogg",
			"dynamic_prop_sounds/shaft_rattle-07.ogg",
			"dynamic_prop_sounds/shaft_rattle-08.ogg",
        },
    },
    ["bath"] = {
        sounds = {
            "dynamic_prop_sounds/water_drip_sink_tub1.ogg",
            "dynamic_prop_sounds/water_drip_sink_tub2.ogg",
            "dynamic_prop_sounds/water_drip_sink_tub3.ogg",
            "dynamic_prop_sounds/water_drip_sink_tub4.ogg",
            "dynamic_prop_sounds/water_drip_sink_tub5.ogg",
        },
    },
    ["sink"] = {
        sounds = {
            "dynamic_prop_sounds/water_drip_sink_tub1.ogg",
            "dynamic_prop_sounds/water_drip_sink_tub2.ogg",
            "dynamic_prop_sounds/water_drip_sink_tub3.ogg",
            "dynamic_prop_sounds/water_drip_sink_tub4.ogg",
            "dynamic_prop_sounds/water_drip_sink_tub5.ogg",
        },
    },
    ["table"] = {
        sounds = {
            "dynamic_prop_sounds/wood_int_creak-01.ogg",
            "dynamic_prop_sounds/wood_int_creak-02.ogg",
			"dynamic_prop_sounds/wood_int_creak-03.ogg",
			"dynamic_prop_sounds/wood_int_creak-04.ogg",
			"dynamic_prop_sounds/wood_int_creak-05.ogg",
			"dynamic_prop_sounds/wood_int_creak-06.ogg",
			"dynamic_prop_sounds/wood_int_creak-07.ogg",
			"dynamic_prop_sounds/wood_int_creak-08.ogg",
			"dynamic_prop_sounds/wood_int_creak-09.ogg",
			"dynamic_prop_sounds/wood_int_creak-10.ogg",
			"dynamic_prop_sounds/wood_int_creak-11.ogg",
			"dynamic_prop_sounds/wood_int_creak-12.ogg",
        },
    },
    ["wood"] = {
        sounds = {
            "dynamic_prop_sounds/wood_int_creak-01.ogg",
            "dynamic_prop_sounds/wood_int_creak-02.ogg",
			"dynamic_prop_sounds/wood_int_creak-03.ogg",
			"dynamic_prop_sounds/wood_int_creak-04.ogg",
			"dynamic_prop_sounds/wood_int_creak-05.ogg",
			"dynamic_prop_sounds/wood_int_creak-06.ogg",
			"dynamic_prop_sounds/wood_int_creak-07.ogg",
			"dynamic_prop_sounds/wood_int_creak-08.ogg",
			"dynamic_prop_sounds/wood_int_creak-09.ogg",
			"dynamic_prop_sounds/wood_int_creak-10.ogg",
			"dynamic_prop_sounds/wood_int_creak-11.ogg",
			"dynamic_prop_sounds/wood_int_creak-12.ogg",
        },
    },
    ["buoy"] = {
        sounds = {
            "dynamic_prop_sounds/buoy_bell-01.ogg",
            "dynamic_prop_sounds/buoy_bell-02.ogg",
            "dynamic_prop_sounds/buoy_bell-03.ogg",
            "dynamic_prop_sounds/buoy_bell-04.ogg",
            "dynamic_prop_sounds/buoy_bell-05.ogg",
            "dynamic_prop_sounds/buoy_ring-01.ogg",
			"dynamic_prop_sounds/buoy_ring-02.ogg",
			"dynamic_prop_sounds/buoy_ring-03.ogg",
			"dynamic_prop_sounds/buoy_ring-04.ogg",
			"dynamic_prop_sounds/buoy_ring-05.ogg",
        },
    },
	["utilitypole01"] = {
		sounds= {
			"dynamic_prop_sounds/pole_wood-01.ogg",
			"dynamic_prop_sounds/pole_wood-02.ogg",
			"dynamic_prop_sounds/pole_wood-03.ogg",
			"dynamic_prop_sounds/pole_wood-04.ogg",
			"dynamic_prop_sounds/pole_wood-05.ogg",
	
		},
	},
	["utilitypole02"] = {
		sounds= {
			"dynamic_prop_sounds/pole_metal-01.ogg",
			"dynamic_prop_sounds/pole_metal-02.ogg",
			"dynamic_prop_sounds/pole_metal-03.ogg",
			"dynamic_prop_sounds/pole_metal-04.ogg",
			"dynamic_prop_sounds/pole_metal-05.ogg",
			"dynamic_prop_sounds/pole_metal-06.ogg",
	
		},
	},
    ["pipe"] = {
        sounds = {
            "dynamic_prop_sounds/pipe_hit-01.ogg",
			"dynamic_prop_sounds/pipe_hit-02.ogg",
			"dynamic_prop_sounds/pipe_hit-03.ogg",
			"dynamic_prop_sounds/pipe_hit-04.ogg",
			"dynamic_prop_sounds/pipe_hit-05.ogg",
        },
    },
    ["rock"] = {
        sounds = {
            "dynamic_prop_sounds/rock_debris-01.ogg",
			"dynamic_prop_sounds/rock_debris-02.ogg",
			"dynamic_prop_sounds/rock_debris-03.ogg",
			"dynamic_prop_sounds/rock_debris-04.ogg",
			"dynamic_prop_sounds/rock_debris-05.ogg",
			"dynamic_prop_sounds/rock_debris-06.ogg",
			"dynamic_prop_sounds/rock_debris-07.ogg",
			"dynamic_prop_sounds/rock_debris-08.ogg",
			"dynamic_prop_sounds/rock_debris-09.ogg",
			"dynamic_prop_sounds/rock_slide-01.ogg",
			"dynamic_prop_sounds/rock_slide-02.ogg",
			"dynamic_prop_sounds/rock_slide-03.ogg",
			"dynamic_prop_sounds/rock_slide-04.ogg",
			"dynamic_prop_sounds/rock_slide-05.ogg",
			"dynamic_prop_sounds/wind_oneshot-01.ogg",
			"dynamic_prop_sounds/wind_oneshot-02.ogg",
			"dynamic_prop_sounds/wind_oneshot-03.ogg",
        },
    },
    ["fence"] = {
        sounds = {
            "dynamic_prop_sounds/fence_chainlink_rattle-01.ogg",
			"dynamic_prop_sounds/fence_chainlink_rattle-02.ogg",
			"dynamic_prop_sounds/fence_chainlink_rattle-03.ogg",
			"dynamic_prop_sounds/fence_chainlink_rattle-04.ogg",
			"dynamic_prop_sounds/fence_chainlink_rattle-05.ogg",
			"dynamic_prop_sounds/fence_chainlink_rattle-06.ogg",
			"dynamic_prop_sounds/fence_chainlink_rattle-07.ogg",
			"dynamic_prop_sounds/fence_rattle-01.ogg",
			"dynamic_prop_sounds/fence_rattle-02.ogg",
			"dynamic_prop_sounds/fence_rattle-03.ogg",
			"dynamic_prop_sounds/fence_rattle-04.ogg",
        },
    },
    ["sign"] = {
        sounds = {
            "dynamic_prop_sounds/sign_metalscratch-01.ogg",
			"dynamic_prop_sounds/sign_metalscratch-02.ogg",
			"dynamic_prop_sounds/sign_metalscratch-03.ogg",
			"dynamic_prop_sounds/sign_metalscratch-04.ogg",
			"dynamic_prop_sounds/sign_metalscratch-05.ogg",
			"dynamic_prop_sounds/sign_metalscratch-06.ogg",
            "dynamic_prop_sounds/car_debris-01.ogg",
            "dynamic_prop_sounds/car_debris-02.ogg",
            "dynamic_prop_sounds/car_debris-03.ogg",
            "dynamic_prop_sounds/car_debris-04.ogg",
        },
    },
    ["stove"] = {
        sounds = {
            "dynamic_prop_sounds/metalshelf_creak-01.ogg",
			"dynamic_prop_sounds/metalshelf_creak-02.ogg",
			"dynamic_prop_sounds/metalshelf_creak-03.ogg",
			"dynamic_prop_sounds/metalshelf_creak-04.ogg",
        },
    },
    ["fridge"] = {
        sounds = {
            "dynamic_prop_sounds/fridge_hum-01.ogg",
			"dynamic_prop_sounds/fridge_hum-02.ogg",
			"dynamic_prop_sounds/fridge_hum-03.ogg",
			"dynamic_prop_sounds/fridge_hum-04.ogg",
			"dynamic_prop_sounds/fridge_hum-05.ogg",
        },
	},
    ["vending"] = {
        sounds = {
            "dynamic_prop_sounds/fridge_hum-01.ogg",
			"dynamic_prop_sounds/fridge_hum-02.ogg",
			"dynamic_prop_sounds/fridge_hum-03.ogg",
			"dynamic_prop_sounds/fridge_hum-04.ogg",
			"dynamic_prop_sounds/fridge_hum-05.ogg",
        },
	},
	["cooler"] = {
        sounds = {
            "dynamic_prop_sounds/fridge_hum-01.ogg",
			"dynamic_prop_sounds/fridge_hum-02.ogg",
			"dynamic_prop_sounds/fridge_hum-03.ogg",
			"dynamic_prop_sounds/fridge_hum-04.ogg",
			"dynamic_prop_sounds/fridge_hum-05.ogg",
        },
    },
	["substation"] = {
        sounds = {
            "dynamic_prop_sounds/transformer_hum-01.ogg",
			"dynamic_prop_sounds/transformer_hum-02.ogg",
			"dynamic_prop_sounds/transformer_hum-03.ogg",
			"dynamic_prop_sounds/transformer_hum-04.ogg",
			"dynamic_prop_sounds/transformer_hum-05.ogg",
        },
    },
    ["models/props_vehicles/"] = {
        sounds = {
            "dynamic_prop_sounds/car_rattle-01.ogg",
            "dynamic_prop_sounds/car_rattle-02.ogg",
            "dynamic_prop_sounds/car_rattle-03.ogg",
            "dynamic_prop_sounds/car_rattle-04.ogg",
            "dynamic_prop_sounds/car_debris-01.ogg",
            "dynamic_prop_sounds/car_debris-02.ogg",
            "dynamic_prop_sounds/car_debris-03.ogg",
            "dynamic_prop_sounds/car_debris-04.ogg",
            "dynamic_prop_sounds/car_creak-01.ogg",
			"dynamic_prop_sounds/car_creak-02.ogg",
			"dynamic_prop_sounds/car_creak-03.ogg",
			"dynamic_prop_sounds/car_creak-04.ogg",
			"dynamic_prop_sounds/car_creak-05.ogg",
			"dynamic_prop_sounds/car_creak-06.ogg",
			"dynamic_prop_sounds/car_creak-07.ogg",
            "dynamic_prop_sounds/metalshelf_creak-01.ogg",
			"dynamic_prop_sounds/metalshelf_creak-02.ogg",
			"dynamic_prop_sounds/metalshelf_creak-03.ogg",
			"dynamic_prop_sounds/metalshelf_creak-04.ogg",
        },
    },
    ["workspace"] = {
        sounds = {
            "dynamic_prop_sounds/server_activity-01.ogg",
            "dynamic_prop_sounds/server_activity-02.ogg",
			"dynamic_prop_sounds/server_activity-03.ogg",
			"dynamic_prop_sounds/server_activity-04.ogg",
			"dynamic_prop_sounds/server_activity-05.ogg",
			"dynamic_prop_sounds/server_activity-06.ogg",
			"dynamic_prop_sounds/server_activity-07.ogg",
			"dynamic_prop_sounds/server_activity-08.ogg",
			"dynamic_prop_sounds/server_activity-09.ogg",
			"dynamic_prop_sounds/server_bip-01.ogg",
			"dynamic_prop_sounds/server_bip-02.ogg",
			"dynamic_prop_sounds/server_bip-03.ogg",
			"dynamic_prop_sounds/server_bip-04.ogg",
			"dynamic_prop_sounds/server_bip-05.ogg",
			"dynamic_prop_sounds/server_bip-06.ogg",
        },
	},
    ["servers"] = {
        sounds = {
            "dynamic_prop_sounds/server_activity-01.ogg",
            "dynamic_prop_sounds/server_activity-02.ogg",
			"dynamic_prop_sounds/server_activity-03.ogg",
			"dynamic_prop_sounds/server_activity-04.ogg",
			"dynamic_prop_sounds/server_activity-05.ogg",
			"dynamic_prop_sounds/server_activity-06.ogg",
			"dynamic_prop_sounds/server_activity-07.ogg",
			"dynamic_prop_sounds/server_activity-08.ogg",
			"dynamic_prop_sounds/server_activity-09.ogg",
			"dynamic_prop_sounds/server_bip-01.ogg",
			"dynamic_prop_sounds/server_bip-02.ogg",
			"dynamic_prop_sounds/server_bip-03.ogg",
			"dynamic_prop_sounds/server_bip-04.ogg",
			"dynamic_prop_sounds/server_bip-05.ogg",
			"dynamic_prop_sounds/server_bip-06.ogg",
        },
    },
    ["securitybank"] = {
        sounds = {
            "dynamic_prop_sounds/server_activity-01.ogg",
            "dynamic_prop_sounds/server_activity-02.ogg",
			"dynamic_prop_sounds/server_activity-03.ogg",
			"dynamic_prop_sounds/server_activity-04.ogg",
			"dynamic_prop_sounds/server_activity-05.ogg",
			"dynamic_prop_sounds/server_activity-06.ogg",
			"dynamic_prop_sounds/server_activity-07.ogg",
			"dynamic_prop_sounds/server_activity-08.ogg",
			"dynamic_prop_sounds/server_activity-09.ogg",
			"dynamic_prop_sounds/server_bip-01.ogg",
			"dynamic_prop_sounds/server_bip-02.ogg",
			"dynamic_prop_sounds/server_bip-03.ogg",
			"dynamic_prop_sounds/server_bip-04.ogg",
			"dynamic_prop_sounds/server_bip-05.ogg",
			"dynamic_prop_sounds/server_bip-06.ogg",
        },
	},
    ["lightbulb"] = {
        sounds = {
            "dynamic_prop_sounds/light_flicker-01.ogg",
			"dynamic_prop_sounds/light_flicker-02.ogg",
			"dynamic_prop_sounds/light_flicker-03.ogg",
			"dynamic_prop_sounds/light_flicker-04.ogg",
        },
	},
    ["flourescent"] = {
        sounds = {
            "dynamic_prop_sounds/flourescent_buzz-01.ogg",
			"dynamic_prop_sounds/flourescent_buzz-02.ogg",
			"dynamic_prop_sounds/flourescent_buzz-03.ogg",
			"dynamic_prop_sounds/flourescent_buzz-04.ogg",
			"dynamic_prop_sounds/flourescent_buzz-05.ogg",
        },
	},
    ["interface"] = {
        sounds = {
            "ambient/machines/combine_terminal_idle1.wav",
            "ambient/machines/combine_terminal_idle2.wav",
			"ambient/machines/combine_terminal_idle3.wav",
			"ambient/machines/combine_terminal_idle4.wav",
        },
	},
--[[    ["combine_soldier"] = {
        sounds = {
            "dynamic_prop_sounds/combine_soldier_radio_talk-01.ogg",
            "dynamic_prop_sounds/combine_soldier_radio_talk-02.ogg",
			"dynamic_prop_sounds/combine_soldier_radio_talk-03.ogg",
			"dynamic_prop_sounds/combine_soldier_radio_talk-04.ogg",
			"dynamic_prop_sounds/combine_soldier_radio_talk-05.ogg",
			"dynamic_prop_sounds/combine_soldier_radio_talk-06.ogg",
			"dynamic_prop_sounds/combine_soldier_radio_talk-07.ogg",
			"dynamic_prop_sounds/combine_soldier_radio_talk-08.ogg",
			"dynamic_prop_sounds/combine_soldier_radio_talk-09.ogg",
			"dynamic_prop_sounds/combine_soldier_radio_talk-10.ogg",
			"dynamic_prop_sounds/combine_soldier_radio_talk-11.ogg",
			"dynamic_prop_sounds/combine_soldier_radio_talk-12.ogg",
			"dynamic_prop_sounds/combine_soldier_radio_talk-13.ogg",
			"dynamic_prop_sounds/combine_soldier_radio_talk-14.ogg",
			"dynamic_prop_sounds/combine_soldier_radio_talk-15.ogg",
        },
	},]]
    ["console"] = {
        sounds = {
            "dynamic_prop_sounds/console_borp-01.ogg",
            "dynamic_prop_sounds/console_borp-02.ogg",
			"dynamic_prop_sounds/console_borp-03.ogg",
			"dynamic_prop_sounds/console_borp-04.ogg",
			"dynamic_prop_sounds/console_borp-05.ogg",
        },
	},
--[[    ["corpse"] = {
        sounds = {
            "dynamic_prop_sounds/fly_buzz-01.ogg",
            "dynamic_prop_sounds/fly_buzz-02.ogg",
			"dynamic_prop_sounds/fly_buzz-03.ogg",
			"dynamic_prop_sounds/fly_buzz-04.ogg",
        },
	},
    ["charple"] = {
        sounds = {
            "dynamic_prop_sounds/fly_buzz-01.ogg",
            "dynamic_prop_sounds/fly_buzz-02.ogg",
			"dynamic_prop_sounds/fly_buzz-03.ogg",
			"dynamic_prop_sounds/fly_buzz-04.ogg",
        },
	},
    ["_bloody"] = {
        sounds = {
            "dynamic_prop_sounds/fly_buzz-01.ogg",
            "dynamic_prop_sounds/fly_buzz-02.ogg",
			"dynamic_prop_sounds/fly_buzz-03.ogg",
			"dynamic_prop_sounds/fly_buzz-04.ogg",
        },
	},]]
    ["powerbox"] = {
        sounds = {
            "dynamic_prop_sounds/power_machine-01.ogg",
            "dynamic_prop_sounds/power_machine-02.ogg",
			"dynamic_prop_sounds/power_machine-03.ogg",
        },
	},
    ["machine"] = {
        sounds = {
            "dynamic_prop_sounds/generic_machine-01.ogg",
            "dynamic_prop_sounds/generic_machine-02.ogg",
			"dynamic_prop_sounds/generic_machine-03.ogg",
        },
	},
    ["radiator"] = {
        sounds = {
            "dynamic_prop_sounds/metalshelf_creak-01.ogg",
			"dynamic_prop_sounds/metalshelf_creak-02.ogg",
			"dynamic_prop_sounds/metalshelf_creak-03.ogg",
			"dynamic_prop_sounds/metalshelf_creak-04.ogg",
			"dynamic_prop_sounds/radiator-01.ogg",
			"dynamic_prop_sounds/radiator-02.ogg",
			"dynamic_prop_sounds/radiator-03.ogg",
			"dynamic_prop_sounds/radiator-04.ogg",
			"dynamic_prop_sounds/radiator-05.ogg",
			"dynamic_prop_sounds/radiator-06.ogg",
        },
    },
    ["boiler"] = {
        sounds = {
			"dynamic_prop_sounds/radiator-01.ogg",
			"dynamic_prop_sounds/radiator-02.ogg",
			"dynamic_prop_sounds/radiator-03.ogg",
			"dynamic_prop_sounds/radiator-04.ogg",
			"dynamic_prop_sounds/radiator-05.ogg",
			"dynamic_prop_sounds/radiator-06.ogg",
        },
    },
    ["cargo"] = {
        sounds = {
            "dynamic_prop_sounds/metal_cargo_hit-01.ogg",
			"dynamic_prop_sounds/metal_cargo_hit-02.ogg",
			"dynamic_prop_sounds/metal_cargo_hit-03.ogg",
			"dynamic_prop_sounds/metal_cargo_hit-04.ogg",
			"dynamic_prop_sounds/metal_cargo_hit-05.ogg",
			"dynamic_prop_sounds/metal_cargo_hit-06.ogg",
        },
    },
    ["boat"] = {
        sounds = {
            "dynamic_prop_sounds/boat_creak-01.ogg",
			"dynamic_prop_sounds/boat_creak-02.ogg",
			"dynamic_prop_sounds/boat_creak-03.ogg",
			"dynamic_prop_sounds/boat_creak-04.ogg",
			"dynamic_prop_sounds/boat_bell-01.ogg",
			"dynamic_prop_sounds/boat_bell-02.ogg",
            "dynamic_prop_sounds/wood_creak-01.ogg",
            "dynamic_prop_sounds/wood_creak-02.ogg",
			"dynamic_prop_sounds/wood_creak-03.ogg",
			"dynamic_prop_sounds/wood_creak-04.ogg",
			"dynamic_prop_sounds/wood_creak-05.ogg",
        },
    },
    --[[["dumpster"] = {
        sounds = {
            "dynamic_prop_sounds/metal_cargo_hit-01.ogg",
			"dynamic_prop_sounds/metal_cargo_hit-02.ogg",
			"dynamic_prop_sounds/metal_cargo_hit-03.ogg",
			"dynamic_prop_sounds/metal_cargo_hit-04.ogg",
			"dynamic_prop_sounds/metal_cargo_hit-05.ogg",
			"dynamic_prop_sounds/metal_cargo_hit-06.ogg",
        },
    },--]]
    ["coolingtank"] = {
        sounds = {
            "dynamic_prop_sounds/metal_hit_deep-01.ogg",
            "dynamic_prop_sounds/metal_hit_deep-02.ogg",
			"dynamic_prop_sounds/metal_hit_deep-03.ogg",
			"dynamic_prop_sounds/metal_hit_deep-04.ogg",
			"dynamic_prop_sounds/metal_hit_deep-05.ogg",
			"dynamic_prop_sounds/metal_hit_deep-06.ogg",
			"dynamic_prop_sounds/metal_hit_deep-07.ogg",
			"dynamic_prop_sounds/metal_hit_deep-08.ogg",
			"dynamic_prop_sounds/metal_hit_deep-09.ogg",
        },
    },
    ["drum"] = {
        sounds = {
            "dynamic_prop_sounds/metal_drum_settle-01.ogg",
			"dynamic_prop_sounds/metal_drum_settle-02.ogg",
			"dynamic_prop_sounds/metal_drum_settle-03.ogg",
			"dynamic_prop_sounds/metal_drum_settle-04.ogg",
			"dynamic_prop_sounds/metal_drum_settle-05.ogg",
			"dynamic_prop_sounds/metal_drum_settle-06.ogg",
			"dynamic_prop_sounds/metal_drum_settle-07.ogg",
			"dynamic_prop_sounds/metal_drum_settle-08.ogg",
        },
    },
    ["radio"] = {
        sounds = {
            "dynamic_prop_sounds/radio_voices-01.ogg",
            "dynamic_prop_sounds/radio_voices-02.ogg",
			"dynamic_prop_sounds/radio_voices-03.ogg",
			"dynamic_prop_sounds/radio_voices-04.ogg",
			"dynamic_prop_sounds/radio_voices-05.ogg",
			"dynamic_prop_sounds/radio_voices-06.ogg",
			"dynamic_prop_sounds/radio_voices-07.ogg",
			"dynamic_prop_sounds/radio_distort-01.ogg",
			"dynamic_prop_sounds/radio_distort-02.ogg",
			"dynamic_prop_sounds/radio_distort-03.ogg",
			"dynamic_prop_sounds/radio_distort-04.ogg",
			"dynamic_prop_sounds/radio_tuning-01.ogg",
			"dynamic_prop_sounds/radio_tuning-02.ogg",
			"dynamic_prop_sounds/radio_loop1.ogg",
			"dynamic_prop_sounds/generic_radio-01.ogg",
			"dynamic_prop_sounds/generic_radio-02.ogg",
			"dynamic_prop_sounds/generic_radio-03.ogg",
			"dynamic_prop_sounds/generic_radio-04.ogg",
			"dynamic_prop_sounds/generic_radio-05.ogg",
        },
	},
    ["dock"] = {
        sounds = {
            "dynamic_prop_sounds/wood_creak-01.ogg",
            "dynamic_prop_sounds/wood_creak-02.ogg",
			"dynamic_prop_sounds/wood_creak-03.ogg",
			"dynamic_prop_sounds/wood_creak-04.ogg",
			"dynamic_prop_sounds/wood_creak-05.ogg",
        },
	},
    ["watertower"] = {
        sounds = {
            "dynamic_prop_sounds/watertower-01.ogg",
            "dynamic_prop_sounds/watertower-02.ogg",
			"dynamic_prop_sounds/watertower-03.ogg",
			"dynamic_prop_sounds/watertower-04.ogg",
			"dynamic_prop_sounds/watertower-05.ogg",
			"dynamic_prop_sounds/watertower-06.ogg",
        },
	},
    ["washingmachine"] = {
        sounds = {
            "dynamic_prop_sounds/washer_run-01.ogg",
			"dynamic_prop_sounds/washer_run-02.ogg",
			"dynamic_prop_sounds/washer_run-03.ogg",
			"dynamic_prop_sounds/washer_run-04.ogg",
        },
	},
    ["dryer"] = {
        sounds = {
            "dynamic_prop_sounds/dryer_run-01.ogg",
            "dynamic_prop_sounds/dryer_run-02.ogg",
			"dynamic_prop_sounds/dryer_run-03.ogg",
        },
	},
}

local AUTO_BLACKLIST = {"tree_stump", "tire", "carparts", "concrete_pipe", "tree_slice", "sign_letter", "wood_fence", "cleat", "fence_trail", "refrigerator01a", "refrigeratorDoor",
"refrigerator03_damaged", "refrigerator02_", "television_console01", "tv_console", "table_console", "boat001a", "boat001b", "boat002b", "boat_wooden01a", "boat_wooden02a", "boat_wooden03a", "boat_smash_break",
"airboat", "swan_boat", "bed_houseboat", "boat_trailer", "boat_covered", "keyboard", "mouse", "tv_monitor", "rocket", "w_", "v_", "c_", "minecart",}
local MANUAL_BLACKLIST = {}
local SILENT_SOUND = "dynamic_prop_sounds/silencefoulcreature.ogg"
local muteSounds = CreateClientConVar(
    "dpa_cl_mutesounds",
    "0",
    true,
    false,
    "Mute Dynamic Prop Ambience on this client."
)

local function isSystemEnabled()
    local serverEnabled = GetConVar("dpa_sv_enabled")
    return (not serverEnabled or serverEnabled:GetBool()) and not muteSounds:GetBool()
end

local function addToBlacklist(word)
    word = string.Trim(string.lower(word or ""))
    if word == "" then return false end
    MANUAL_BLACKLIST[word] = true
    return true
end

local function isBlacklisted(model)
    local lowerModel = string.lower(model or "")

    for _, word in ipairs(AUTO_BLACKLIST) do
        if string.find(lowerModel, string.lower(word), 1, true) then
            return true
        end
    end

    for word in pairs(MANUAL_BLACKLIST) do
        if string.find(lowerModel, word, 1, true) then
            return true
        end
    end

    return false
end

local function timerName(ent)
    return "DMB_DynamicPropAmbience_" .. ent:EntIndex()
end

local function stopPropSounds(ent)
    if not ent then return end

    local name = ent.DMBPropAmbienceTimer or timerName(ent)
    timer.Remove(name)

    if ent.DMBPropAmbienceSound and IsValid(ent) then
        ent:StopSound(ent.DMBPropAmbienceSound)
        ent:EmitSound(SILENT_SOUND, 0, 100, 0, CHAN_STATIC)
    end

    ent.DMBPropAmbienceSound = nil
    ent.DMBPropAmbienceTimer = nil
    ent.DMBPropAmbienceActive = nil
end

local function findSoundCategory(modelName)
    for propType in pairs(OTHER_PROPS) do
        if string.find(modelName, propType, 1, true) then
            return propType
        end
    end
end

local function schedulePropSounds(ent)
    if not isSystemEnabled() then return end
    if not IsValid(ent) or not ent.GetModel then return end

    local modelName = string.lower(ent:GetModel() or "")
    if modelName == "" or isBlacklisted(modelName) then return end

    local soundCategory = findSoundCategory(modelName)
    if not soundCategory or ent.DMBPropAmbienceActive then return end

    local sounds = OTHER_PROPS[soundCategory] and OTHER_PROPS[soundCategory].sounds or nil
    if not sounds or #sounds == 0 then return end

    ent.DMBPropAmbienceActive = true
    ent.DMBPropAmbienceTimer = timerName(ent)

    timer.Create(ent.DMBPropAmbienceTimer, math.random(10, 30), 0, function()
        if not IsValid(ent) or not isSystemEnabled() then
            stopPropSounds(ent)
            return
        end

        local selectedSound = table.Random(sounds)
        ent.DMBPropAmbienceSound = selectedSound
        ent:EmitSound(selectedSound, 70, math.random(90, 110), 1, CHAN_STATIC)
    end)
end

local function stopAllPropSounds()
    for _, ent in ipairs(ents.GetAll()) do
        if ent.DMBPropAmbienceActive then
            stopPropSounds(ent)
        end
    end
end

hook.Add("EntityRemoved", "DMB_DynamicPropAmbienceCleanup", function(ent)
    if ent and ent.DMBPropAmbienceTimer then
        timer.Remove(ent.DMBPropAmbienceTimer)
    end
end)

timer.Create("DMB_DynamicPropAmbienceScan", 5, 0, function()
    if not isSystemEnabled() then
        stopAllPropSounds()
        return
    end

    for _, ent in ipairs(ents.GetAll()) do
        schedulePropSounds(ent)
    end
end)

cvars.AddChangeCallback("dpa_cl_mutesounds", function(_, _, newValue)
    if tobool(newValue) then
        stopAllPropSounds()
    end
end, "DMB_DynamicPropAmbienceMute")

concommand.Add("dpa_blacklist_addprop", function(_, _, args)
    if addToBlacklist(args[1]) then
        MsgN("[Dynamic Prop Ambience] Added local blacklist keyword: " .. args[1])
    else
        MsgN("[Dynamic Prop Ambience] Usage: dpa_blacklist_addprop <model keyword>")
    end
end)
