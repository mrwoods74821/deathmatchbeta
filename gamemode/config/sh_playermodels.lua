-- Player-model registrations integrated from the selected Workshop items.
-- NPC registrations and NPC-only model families were intentionally excluded.

-- Workshop item 3200036788
local function AddPlayerModel( name, model )
    list.Set( "PlayerOptionsModel", name, model )
    player_manager.AddValidModel( name, model )
end

AddPlayerModel( "FF37's Trenchcoat Metrocop", "models/player/ff37tc_police.mdl" )
list.Set( "PlayerOptionsAnimations", "FF37's Trenchcoat Metrocop", 		{ "menu_Combine" } )

-- Workshop item 3747355883
player_manager.AddValidModel( "Gasmask Citizen", 		"models/player/thefunnymann/gritty/gasmask_pm.mdl" );
list.Set( "PlayerOptionsModel", "Gasmask Citizen", 	"models/player/thefunnymann/gritty/gasmask_pm.mdl" );
list.Set( "ModelAnimations", "models/player/thefunnymann/gritty/gasmask_pm.mdl", {
    "pose_standing_01",
    "pose_standing_02",
    "pose_standing_04",
    "idle_all_scared",
    "idle_fist"
})

list.Set( "PlayerOptionsAnimations", "Gasmask Citizen", 	{ "pose_standing_01", "pose_standing_02", "pose_standing_04", "idle_all_scared", "idle_fist" } )

-- Workshop item 2953312772
player_manager.AddValidModel( "Conscript Male 1", 		"models/player/group04c/male_01.mdl" );
list.Set( "PlayerOptionsModel", "Conscript Male 1", 	"models/player/group04c/male_01.mdl" );

list.Set( "PlayerOptionsAnimations", "Conscript Male 1", 	{ "menu_combine" } )

player_manager.AddValidModel( "Conscript Male 2", 		"models/player/group04c/male_02.mdl" );
list.Set( "PlayerOptionsModel", "Conscript Male 2", 	"models/player/group04c/male_02.mdl" );

list.Set( "PlayerOptionsAnimations", "Conscript Male 2", 	{ "menu_combine" } )

player_manager.AddValidModel( "Conscript Male 5", 		"models/player/group04c/male_05.mdl" );
list.Set( "PlayerOptionsModel", "Conscript Male 5", 	"models/player/group04c/male_05.mdl" );

list.Set( "PlayerOptionsAnimations", "Conscript Male 5", 	{ "menu_combine" } )

player_manager.AddValidModel( "Conscript Male 6", 		"models/player/group04c/male_06.mdl" );
list.Set( "PlayerOptionsModel", "Conscript Male 6", 	"models/player/group04c/male_06.mdl" );

list.Set( "PlayerOptionsAnimations", "Conscript Male 6", 	{ "menu_combine" } )

player_manager.AddValidModel( "Conscript Male 7", 		"models/player/group04c/male_07.mdl" );
list.Set( "PlayerOptionsModel", "Conscript Male 7", 	"models/player/group04c/male_07.mdl" );

list.Set( "PlayerOptionsAnimations", "Conscript Male 7", 	{ "menu_combine" } )

player_manager.AddValidModel( "Conscript Male 8", 		"models/player/group04c/male_08.mdl" );
list.Set( "PlayerOptionsModel", "Conscript Male 8", 	"models/player/group04c/male_08.mdl" );

list.Set( "PlayerOptionsAnimations", "Conscript Male 8", 	{ "menu_combine" } )

player_manager.AddValidModel( "Conscript Male 9", 		"models/player/group04c/male_09.mdl" );
list.Set( "PlayerOptionsModel", "Conscript Male 9", 	"models/player/group04c/male_09.mdl" );

list.Set( "PlayerOptionsAnimations", "Conscript Male 9", 	{ "menu_combine" } )

player_manager.AddValidModel( "Conscript Male 4", 		"models/player/group04c/male_04.mdl" );
list.Set( "PlayerOptionsModel", "Conscript Male 4", 	"models/player/group04c/male_04.mdl" );

list.Set( "PlayerOptionsAnimations", "Conscript Male 4", 	{ "menu_combine" } )

player_manager.AddValidModel( "Conscript Male 3", 		"models/player/group04c/male_03.mdl" );
list.Set( "PlayerOptionsModel", "Conscript Male 3", 	"models/player/group04c/male_03.mdl" );

list.Set( "PlayerOptionsAnimations", "Conscript Male 3", 	{ "menu_combine" } )

-------------------------------------------------------------------------------------------------------------

player_manager.AddValidModel( "Conscript Female 1", 		"models/player/group04c/female_01.mdl" );
list.Set( "PlayerOptionsModel", "Conscript Female 1", 	"models/player/group04c/female_01.mdl" );

list.Set( "PlayerOptionsAnimations", "Conscript Female 1", 	{ "menu_combine" } )

player_manager.AddValidModel( "Conscript Female 2", 		"models/player/group04c/female_02.mdl" );
list.Set( "PlayerOptionsModel", "Conscript Female 2", 	"models/player/group04c/female_01.mdl" );

list.Set( "PlayerOptionsAnimations", "Conscript Female 2", 	{ "menu_combine" } )

player_manager.AddValidModel( "Conscript Female 3", 		"models/player/group04c/female_03.mdl" );
list.Set( "PlayerOptionsModel", "Conscript Female 3", 	"models/player/group04c/female_03.mdl" );

list.Set( "PlayerOptionsAnimations", "Conscript Female 3", 	{ "menu_combine" } )

player_manager.AddValidModel( "Conscript Female 4", 		"models/player/group04c/female_04.mdl" );
list.Set( "PlayerOptionsModel", "Conscript Female 4", 	"models/player/group04c/female_04.mdl" );

list.Set( "PlayerOptionsAnimations", "Conscript Female 4", 	{ "menu_combine" } )

player_manager.AddValidModel( "Conscript Female 5", 		"models/player/group04c/female_06.mdl" );
list.Set( "PlayerOptionsModel", "Conscript Female 5", 	"models/player/group04c/female_06.mdl" );

list.Set( "PlayerOptionsAnimations", "Conscript Female 5", 	{ "menu_combine" } )

player_manager.AddValidModel( "Conscript Female 6", 		"models/player/group04c/female_07.mdl" );
list.Set( "PlayerOptionsModel", "Conscript Female 6", 	"models/player/group04c/female_07.mdl" );

list.Set( "PlayerOptionsAnimations", "Conscript Female 6", 	{ "menu_combine" } )

-- Workshop item 2889583037
player_manager.AddValidModel( "E3 Hydra Soldier", 		"models/player/combine_soldier_hydra_pm.mdl" );
list.Set( "PlayerOptionsModel", "E3 Hydra Soldier", 	"models/player/combine_soldier_hydra_pm.mdl" );

list.Set( "PlayerOptionsAnimations", "E3 Hydra Soldier", 	{ "menu_combine" } )
