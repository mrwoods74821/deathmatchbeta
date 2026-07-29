local default_blacklist = table.concat( { 

	"npc_manhack",
	"npc_turret_floor",
	"npc_antlion",
	"npc_antlion_grub", 
	"npc_antlion_worker",
	"npc_cscanner",
	"npc_helicopter",
	"npc_clawscanner", 
	"npc_rollermine",
	"npc_rollermine_friendly",
	"npc_rollermine_hacked",
	"npc_turret_floor_resistance",
	"models/Combine_Scanner.mdl",
	"models/manhack.mdl",
	"models/dog.mdl",
	"models/shield_scanner.mdl",
	"models/props_c17/FurnitureMattress001a.mdl",
	"models/props_phx/mechanics/mech2.mdl",
	"models/props_phx/mechanics/mech3.mdl" 
	
	}, ", " )
	
local default_bloodswap = table.concat( {

	"npc_strider",
	"npc_hunter",
	"npc_combinegunship",
	"npc_combinedropship",
	"models/renderng_regression_test_hunter.mdl",
	"models/hunter.mdl"

}, ", " )

local hlth_type_help = [[What variable ragdoll health is based on.
One, two, and three are affected by the 'gibbing_health_mult' convar while fixed number is changed with the 'fixed_health_amount' convar; 
	1 = Entity max health, ragdoll health will be based on the max health of the entity the ragdoll is from. 
	2 = Entity volume, ragdoll health will be based on its owner's volume, it is also divided by 16 to avoid being too large (may also have an exponential increase).
	3 = Cubed entity volume, same premise of 2 but the volume is cubed to avoid exponiation, this one is multiplied by 4 to avoid being too low.
	4 = Fixed number, each ragdoll will have this amount of health.]]
local hmm = { FCVAR_ARCHIVE, FCVAR_USERINFO }

local enabled 		= CreateConVar( "gibbing_enabled", 				 		1,    hmm, "Enable or disable the addon.", 0 )
local health_mult 	= CreateConVar( "gibbing_health_mult", 			 		2,    hmm, "The health multiplier of ragdolls if 'gibbing_health_type' is set to 1 or 2.", 0 )
local reset_delay 	= CreateConVar( "gibbing_reset_delay", 			 		1,    hmm, "The amount of time to reset taken damage. Set this number higher to have a set health rather than a threshold", 0 )
local max_gibs 		= CreateConVar( "gibbing_max_gibs", 			 		60,   hmm, "The max amount of gibs allowed at once.", 0 )
local min_health 	= CreateConVar( "gibbing_min_health", 			 		40,   hmm, "The minimum amount of health allowed for ragdolls.", 1 )
local amount 		= CreateConVar( "gibbing_gib_spawnrate", 		 		12,   hmm, "How much gibs to be spawned", 1, 32 )
local despawn_time 	= CreateConVar( "gibbing_despawn_time", 		 		15,   hmm, "How long it takes for gibs to be despawned in seconds.", 0 )
local health_type 	= CreateConVar( "gibbing_health_type", 			 		1,    hmm, hlth_type_help, 1, 4 )
local fixed_health 	= CreateConVar( "gibbing_fixed_health", 		 		100,  hmm, "What the fixed health for ragdolls will be if 'gibbing_health_type' is set to 3, it is unaffected by 'gibbing_min_health'.", 1 )
local sndbx_health	= CreateConVar( "gibbing_sandbox_health", 		 		100,  hmm, "How much health do ragdolls created from the spawnmenu have?", 1 )
local explosive		= CreateConVar( "gibbing_explosions_only", 		 		0,    hmm, "Whether or not only explosive damage can do damage.", 0 )
local firetime		= CreateConVar( "gibbing_burn_duration", 		 		4,    hmm, "How long should flaming gibs burn for.", 0, 60 )
local side_vel		= CreateConVar( "gibbing_max_side_velocity", 	 		2000, hmm, "The max velocity gibs can have sideways (x, y).", 100, 10000 )
local max_vert_vel	= CreateConVar( "gibbing_max_vertical_velocity", 		2500, hmm, "The max velocity gibs have going up.", 0, 10000 )
local min_vert_vel	= CreateConVar( "gibbing_min_vertical_velocity", 		500,  hmm, "The minimum velocity gibs have going up, or the highest they have going down.", -10000, 10000 )
local vel_exp		= CreateConVar( "gibbing_velocity_scale_exponent",		1.25, hmm, "This number changes how much farther gibs fly based on their size", 1, 3 )	
local vanilla_rags	= CreateConVar( "gibbing_vanilla_player_rags",	 		1,	  hmm, "If the player's ragdoll is removed when they respawn.", 0, 1 )
local player_gibs	= CreateConVar( "gibbing_player_respawn_gibs_despawn",	1,	  hmm, "If player gibs despawn when the player respawns.", 0, 1 )
local server_rags	= CreateConVar( "gibbing_serverside_player_ragdolls",	1,    hmm, "If player ragdolls should be serversided.", 0, 1 )
local stain_ents	= CreateConVar( "gibbing_blood_stains_entities",		1,	  hmm, "Should blood decals spawned from a gibbed entity stain other entites.", 0, 1 )
local client_gibs	= CreateConVar( "gibbing_clientsided_gibs",				0,	  hmm, "If all gibs spawned regardless if they came from a server ragdoll should be clientsided", 0, 1 )
local sandbx_rags	= CreateConVar( "gibbing_sandbox_ragdolls_gibbable",	0,	  hmm, "Toggles if ragdolls spawned by the spawnmenu should be gibbable.", 0, 1 )
local shrivel_time	= CreateConVar( "gibbing_gib_shrivel_time",				1,	  hmm, "How long it takes for gibs to shrivel away.", 0, 5 )
local gibbable_plys	= CreateConVar( "gibbing_players_are_gibbable",			1,	  hmm, "Simply just if players should be gibbable.", 0, 1 )
local blacklist		= CreateConVar( "gibbing_blacklist", default_blacklist, { FCVAR_ARCHIVE, FCVAR_USERINFO, FCVAR_PROTECTED } )
local bloodswap		= CreateConVar( "gibbing_bloodswap_list", default_bloodswap, { FCVAR_ARCHIVE, FCVAR_USERINFO, FCVAR_PROTECTED } )

local cl_indie_from_sv	= CreateConVar( "gibbing_independent_client_settings", 0, hmm, "If client gibbing should be based from the client's settings rather than the server's.", 0, 1 )

local effects_enabled	= CreateClientConVar( "cl_gibbing_effects_enabled",			1,		true, true, "Toggles if effects should be created.", 0, 1 )
local blood_frequency	= CreateClientConVar( "cl_gibbing_blood_frequency", 		10, 	true, true, "The amount of blood effects produced within a second per gib.", 0.2, 100 )
local fresh				= CreateClientConVar( "cl_gibbing_fresh_time", 				3, 		true, true, "How long should gibs actually be making effects for.", 0, 60 )
local effect_dist		= CreateClientConVar( "cl_gibbing_effect_distance", 		4096,	true, true, "The maximum distance for effects to be drawn", 100, 10000 )
local size_lengthifier	= CreateClientConVar( "cl_gibbing_size_affects_fresh_time",	1, 		true, true, "Turning this on will make it so that the size of the gibs will increase how long they stay fresh for.", 0 )
local sl_mult			= CreateClientConVar( "cl_gibbing_size_aft_mult", 			1, 		true, true, "(AFT stands for: \"Affects Fresh Time\") The multiplier for how much the size should affect the freshness duration, will not do anything if 'cl_gibbing_size_affects_fresh_time' is off.", 0.1, 4 )
local gibs_per_batch	= CreateClientConVar( "cl_gibbing_gibs_per_batch", 			12, 	true, true, [[Per how many gibs should it take to decrease the effect frequency, basically more gibs = less effects per second.
This is also affected by the current effect frequency set, equation is: Delay between effects: 1 / ( frequency / ( num of viable gibs / ( gibs per batch / ( frequency / 100 ) ) ) ), number only increases and stays the same at a frequency of 100.]], 4, 64 )
-- Add all client mirror convars
local cl_enabled		= CreateClientConVar( "cl_gibbing_enabled", 					1, 		true, true, "Enables and disables clientsided gibbing on the client, will only do something if 'gibbing_independent_client_settings' is on.", 0 )
local cl_health_mult	= CreateClientConVar( "cl_gibbing_health_mult",					2, 		true, true, "The health multiplier for clientsided ragdolls on the client, will only do something if 'gibbing_independent_client_settings' is on.", 0 )
local cl_max_gibs		= CreateClientConVar( "cl_gibbing_max_gibs",					60, 	true, true, "The max amount of client gibs allowed on the client at once, will only do something if 'gibbing_independent_client_settings' is on.", 0 )
local cl_min_health		= CreateClientConVar( "cl_gibbing_min_health",					40, 	true, true, "Minimum health a client ragdoll can have on the client, will only do something if 'gibbing_independent_client_settings' is on.", 1 )
local cl_amount			= CreateClientConVar( "cl_gibbing_gib_spawnrate",				12, 	true, true, "Amount of client gibs to spawn when something gibs clientside, will only do something if 'gibbing_independent_client_settings' is on.", 1, 32 )
local cl_despawn_time	= CreateClientConVar( "cl_gibbing_despawn_time",				15, 	true, true, "How long it takes for client gibs to start being removed on the client, will only do something if 'gibbing_independent_client_settings' is on.", 0 )
local cl_health_type	= CreateClientConVar( "cl_gibbing_health_type",					1,		true, true, [[Which variable client ragdoll health should be based on for the client.
Only the first three are affected by the 'cl_gibbing_health_mult' and 'cl_gibbing_min_health' convars, four is changed by the 'cl_gibbing_fixed_health' convar;
	1 = Entities max health.
	2 = Entities volume, increases exponentially.
	3 = Entities cubed volume, useful if you don't want an exponential increase trend in health values.
	4 = Fixed value, each health value is the same.
This will only do something if 'gibbing_independent_client_settings' is on.]], 1, 4 )
local cl_fixed_health	= CreateClientConVar( "cl_gibbing_fixed_health",				100,	true, true, "The fixed health value for client ragdolls on the client if 'cl_gibbing_health_type' is set to 4, will only do something if 'gibbing_independent_client_settings' is on.", 1 )
local cl_explosive		= CreateClientConVar( "cl_gibbing_explosions_only", 			0,		true, true, "If the only form of damage things can take on the client is explosive damage, will only do something if 'gibbing_independent_client_settings' is on.", 0 )
local cl_side_vel		= CreateClientConVar( "cl_gibbing_max_side_velocity",			2000,	true, true, "The highest horizontal velocity for client gibs on the client, will only do something if 'gibbing_independent_client_settings' is on.", 100, 10000 )
local cl_max_vert_vel	= CreateClientConVar( "cl_gibbing_max_vertical_velocity",		2500,	true, true, "Highest vertcial velocity for client gibs on the client, will only do something if 'gibbing_independent_client_settings' is on.", 0, 10000 )
local cl_min_vert_vel	= CreateClientConVar( "cl_gibbing_min_vertical_velocity",		500,	true, true, "Lowest vertical velocity for client gibs on the client, set to a negative for gibs to go downwards, will only do something if 'gibbing_independent_client_settings' is on.", -10000, 10000 )
local cl_vel_exp		= CreateClientConVar( "cl_gibbing_velocity_scale_exponent",		1.25,	true, true, "How much farther should client gibs fly based on their size on the client, will only do something if 'gibbing_independent_client_settings' is on.", 1, 3 )
local cl_player_gibs	= CreateClientConVar( "cl_gibbing_player_respawn_gibs_despawn",	1,	  	true, true, "If client player gibs should despawn when the player respawns on the client, will only do something if 'gibbing_independent_client_settings' is on.", 0, 1 )
local cl_stain_ents		= CreateClientConVar( "cl_gibbing_blood_stains_entities",		1,		true, true, "If clientsided gibbing should stain entities on the client, will only do something if 'gibbing_independent_client_settings' is on.", 0, 1 )
local cl_shrivel_time	= CreateClientConVar( "cl_gibbing_gib_shrivel_time",			1,		true, true, "How long it takes for client gibs to fully shrink away on the client, will only do something if 'gibbing_independent_client_settings' is on.", 0, 5 )
local cl_gibbable_plys	= CreateClientConVar( "cl_gibbing_players_are_gibbable",		1,		true, true, "If players should be gibbable clientside, will only do something if 'gibbing_independent_client_settings' is on.", 0, 1 )
local cl_blacklist		= CreateClientConVar( "cl_gibbing_blacklist",	default_blacklist, 	true, true )
local cl_bloodswap		= CreateClientConVar( "cl_gibbing_bloodswap",	default_bloodswap, 	true, true )

local text 				= CreateClientConVar( "gibbing_internal_ra", "", false ) -- internal thing, no touchey

local gib_cvars	= {

	[ "gibbing_enabled" ] 						= enabled,
	[ "gibbing_health_mult" ] 					= health_mult,
	[ "gibbing_reset_delay" ] 					= reset_delay,
	[ "gibbing_max_gibs" ] 						= max_gibs,
	[ "gibbing_min_health" ] 					= min_health,
	[ "gibbing_gib_spawnrate" ] 				= amount,
	[ "gibbing_despawn_time" ] 					= despawn_time,
	[ "gibbing_health_type" ] 					= health_type,
	[ "gibbing_fixed_health" ] 					= fixed_health,
	[ "gibbing_sandbox_health" ] 				= sndbx_health,
	[ "gibbing_explosions_only" ] 				= explosive,
	[ "gibbing_burn_duration" ] 				= firetime,
	[ "gibbing_fresh_time" ] 					= fresh,
	[ "gibbing_max_side_velocity" ] 			= side_vel,
	[ "gibbing_max_vertical_velocity" ] 		= max_vert_vel,
	[ "gibbing_min_vertical_velocity" ] 		= min_vert_vel,
	[ "gibbing_velocity_scale_exponent" ]		= vel_exp,
	[ "gibbing_vanilla_player_rags" ] 			= vanilla_rags,
	[ "gibbing_player_respawn_gibs_despawn" ] 	= player_gibs,
	[ "gibbing_serverside_player_ragdolls" ]	= server_rags,
	[ "gibbing_blood_stains_entities" ]			= stain_ents,
	[ "gibbing_clientsided_gibs" ]				= client_gibs,
	[ "gibbing_sandbox_ragdolls_gibbable" ]		= sandbx_rags,
	[ "gibbing_gib_shrivel_time" ]				= shrivel_time,
	[ "gibbing_independent_client_settings" ]	= cl_indie_from_sv,
	[ "gibbing_players_are_gibbable" ]			= gibbable_plys,
	[ "gibbing_blacklist" ] 					= blacklist,
	[ "gibbing_bloodswap_list" ]				= bloodswap
	
}

local client_cvars = {

	[ "cl_gibbing_effects_enabled" ]				= effects_enabled,
	[ "cl_gibbing_blood_frequency" ]				= blood_frequency,
	[ "cl_gibbing_fresh_time" ]						= fresh,
	[ "cl_gibbing_effect_distance" ]				= effect_dist,
	[ "cl_gibbing_size_affects_fresh_time" ]		= size_lengthifier,
	[ "cl_gibbing_size_aft_mult" ]					= sl_mult,
	[ "cl_gibbing_gibs_per_batch" ]					= gibs_per_batch,
	
	[ "cl_gibbing_enabled" ]						= cl_enabled,
	[ "cl_gibbing_health_mult" ]					= cl_health_mult,
	[ "cl_gibbing_max_gibs" ]						= cl_max_gibs,
	[ "cl_gibbing_min_health" ]						= cl_min_health,
	[ "cl_gibbing_gib_spawnrate" ]					= cl_amount,
	[ "cl_gibbing_despawn_time" ]					= cl_despawn_time,
	[ "cl_gibbing_health_type" ]					= cl_health_type,
	[ "cl_gibbing_fixed_health" ]					= cl_fixed_health,
	[ "cl_gibbing_explosions_only" ]				= cl_explosive,
	[ "cl_gibbing_max_side_velocity" ]				= cl_side_vel,
	[ "cl_gibbing_max_vertical_velocity" ]			= cl_max_vert_vel,
	[ "cl_gibbing_min_vertcial_velocity" ]			= cl_min_vert_vel,
	[ "cl_gibbing_velocity_scale_exponent" ]		= cl_vel_exp,
	[ "cl_gibbing_player_respawn_gibs_despawn" ]	= cl_player_gibs,
	[ "cl_gibbing_blood_stains_entities" ]			= cl_stain_ents,
	[ "cl_gibbing_gib_shrivel_time" ]				= cl_shrivel_time,
	[ "cl_gibbing_players_are_gibbable" ]			= cl_gibbable_plys,
	[ "cl_gibbing_blacklist" ]						= cl_blacklist,
	[ "cl_gibbing_bloodswap" ]						= cl_bloodswap
	
}


concommand.Add( "gibbing_clear_gibs", function( ply )

	if ( !ply:IsAdmin() ) then return end
	
	local gibs = hook.Run( "RequestGibTable" )
	
	while ( #gibs > 0 ) do
	
		local length 	= #gibs
		local ent 		= gibs[ #gibs ]
		
		if ( !IsValid( ent ) ) then table.remove( gibs, length )
		else
		
			ent:Remove() 
			table.remove( gibs, length )
			
		end
		
	end
	
	net.Start( "ClearClientGibs" )
	net.Broadcast()
	
end, nil, "Cleans up all gibs and ones on players' client." )

concommand.Add( "cl_gibbing_clear_gibs", function( ply )

	net.Start( "ClearClientGibs" )
	net.Send( ply )

end, nil, "Clears all clientsided gibs." )

concommand.Add( "gibbing_reset", function( ply, cmd, args, argStr )

	if ( !ply:IsAdmin() ) then return end
	
	local args_tbl = string.Split( argStr, " " )
	
	for index, arg in ipairs( args_tbl ) do
	
		for name, cvar in pairs( gib_cvars ) do
		
			if ( arg == name ) then cvar:Revert() end
		
		end
	
	end
	
end, function( cmd, argStr, args ) 

	local options = {}
	
	for index, cvar in pairs( gib_cvars ) do
	
		local arg = string.Split( argStr, " " )
	
		if ( string.StartsWith( index, string.Trim( string.TrimRight( arg[ #arg ] ) ) ) ) then
		
			table.insert( options, 1, index )
			
		end
		
	end
	
	return options
	
end, "Revert a console variable to its default value." )

concommand.Add( "cl_gibbing_reset", function( ply, cmd, args, argStr )
	
	local args_tbl = string.Split( argStr, " " )
	
	for index, arg in ipairs( args_tbl ) do
	
		for name, cvar in pairs( client_cvars ) do
		
			if ( arg == name ) then cvar:Revert() end
		
		end
	
	end
	
end, function( cmd, argStr, args ) 

	local options = {}
	
	for index, cvar in pairs( client_cvars ) do
	
		local arg = string.Split( argStr, " " )
	
		if ( string.StartsWith( index, string.Trim( string.TrimRight( arg[ #arg ] ) ) ) ) then
		
			table.insert( options, 1, index )
			
		end
		
	end
	
	return options
	
end, "Revert a client console variable to its default value." )

concommand.Add( "gibbing_reset_all", function( ply )

	if ( !ply:IsAdmin() ) then return end
	
	for index, cvar in ipairs( gib_cvars ) do cvar:Revert() end
	
end, nil, "Reset all console variables to their default values." )

concommand.Add( "cl_gibbing_reset_all", function( ply )
	
	for index, cvar in ipairs( client_cvars ) do cvar:Revert() end
	
end, nil, "Reset all client console variables to their default values." )

concommand.Add( "gibbing_blacklist_add", function( ply, cmd, args, argStr )

	if ( !ply:IsAdmin() ) then return end
	
	local tbl_blacklist = string.Split( blacklist:GetString(), ", " )
	local args_tbl = string.Split( string.Trim( argStr, '"' ), ", " )
	
	for index, arg in ipairs( args_tbl ) do 
	
		arg = string.Trim( arg, ", \"" )
		table.insert( tbl_blacklist, 1, arg )
		
	end
	
	blacklist:SetString( table.concat( tbl_blacklist, ", " ) )
	
end, function( cmd, argStr, args ) 

	local options = {}
	local mdl_npc = { "npc_", "models/" }
	
	for index, pre in ipairs( mdl_npc ) do
	
		local args_tbl = string.Split( argStr, ", " )
	
		if ( string.StartsWith( mdl_npc[ index ], string.Trim( string.TrimRight( args_tbl[ #args_tbl ] ) ) ) ) then
		
			table.insert( options, 1, pre )
			
		end
		
	end
	
	return options
	
end , "Add a NPC class, model, or even Nextbot class to the blacklist." )

concommand.Add( "cl_gibbing_blacklist_add", function( ply, cmd, args, argStr )
	
	local tbl_blacklist = string.Split( cl_blacklist:GetString(), ", " )
	local args_tbl = string.Split( string.Trim( argStr, '"' ), ", " )
	
	for index, arg in ipairs( args_tbl ) do 
	
		arg = string.Trim( arg, ", \"" )
		table.insert( tbl_blacklist, 1, arg )
		
	end
	
	cl_blacklist:SetString( table.concat( tbl_blacklist, ", " ) )
	
end, function( cmd, argStr, args ) 

	local options = {}
	local mdl_npc = { "npc_", "models/" }
	
	for index, pre in ipairs( mdl_npc ) do
	
		local args_tbl = string.Split( argStr, ", " )
	
		if ( string.StartsWith( mdl_npc[ index ], string.Trim( string.TrimRight( args_tbl[ #args_tbl ] ) ) ) ) then
		
			table.insert( options, 1, pre )
			
		end
		
	end
	
	return options
	
end , "Add a NPC class, model, or even Nextbot class to the client blacklist." )

concommand.Add( "gibbing_blacklist_remove", function( ply, cmd, args, argStr )

	if ( !ply:IsAdmin() ) then return end
	
	local tbl_blacklist = string.Split( blacklist:GetString(), ", " )
	local target_keys = {}
	local args_tbl = string.Split( string.Trim( argStr, '"' ), ", " )
	
	for index, arg in ipairs( args_tbl ) do
		
		arg = string.Trim( arg, ", \"" )
		
		if ( table.HasValue( tbl_blacklist, arg ) ) then
		
			table.insert( target_keys, 1, arg )
		
		end
		
	end
	
	for index, key in ipairs( target_keys ) do
	
		table.RemoveByValue( tbl_blacklist, key )
		
	end
	
	blacklist:SetString( table.concat( tbl_blacklist, ", " ) )
	
end, function( cmd, argStr, args ) 

	local options = {}
	local tbl_blacklist = string.Split( blacklist:GetString(), ", " )
	local args_tbl = string.Split( argStr, " " )
	
	for index, entry in ipairs( tbl_blacklist ) do
	
		if ( string.StartsWith( tbl_blacklist[ index ], string.Trim( string.TrimRight( args_tbl[ #args_tbl ] ) ) ) == true ) then
		
			table.insert( options, 1, tbl_blacklist[ index ] )
			
		end
		
	end
	
	return options
	
end, "Remove an item from the blacklist." )

concommand.Add( "cl_gibbing_blacklist_remove", function( ply, cmd, args, argStr )
	
	local tbl_blacklist = string.Split( cl_blacklist:GetString(), ", " )
	local target_keys = {}
	local args_tbl = string.Split( string.Trim( argStr, '"' ), ", " )
	
	for index, arg in ipairs( args_tbl ) do
		
		arg = string.Trim( arg, ", \"" )
		
		if ( table.HasValue( tbl_blacklist, arg ) ) then
		
			table.insert( target_keys, 1, arg )
		
		end
		
	end
	
	for index, key in ipairs( target_keys ) do
	
		table.RemoveByValue( tbl_blacklist, key )
		
	end
	
	cl_blacklist:SetString( table.concat( tbl_blacklist, ", " ) )
	
end, function( cmd, argStr, args ) 

	local options = {}
	local tbl_blacklist = string.Split( cl_blacklist:GetString(), ", " )
	local args_tbl = string.Split( argStr, " " )
	
	for index, entry in ipairs( tbl_blacklist ) do
	
		if ( string.StartsWith( tbl_blacklist[ index ], string.Trim( string.TrimRight( args_tbl[ #args_tbl ] ) ) ) == true ) then
		
			table.insert( options, 1, tbl_blacklist[ index ] )
			
		end
		
	end
	
	return options
	
end, "Remove an item from the client blacklist." )

concommand.Add( "gibbing_blacklist_print", function()

	local tbl_blacklist = string.Split( blacklist:GetString(), ", " )
	PrintTable( tbl_blacklist )
	
end, nil, "Prints the blacklist to the console" )

concommand.Add( "cl_gibbing_blacklist_print", function()

	local tbl_blacklist = string.Split( blacklist:GetString(), ", " )
	PrintTable( tbl_blacklist )
	
end, nil, "Prints the client blacklist to the console" )

concommand.Add( "gibbing_bloodswap_list_add", function( ply, cmd, args, argStr )

	if ( !ply:IsAdmin() ) then return end
	
	local tbl_bloodswap = string.Split( bloodswap:GetString(), ", " )
	local args_tbl = string.Split( string.Trim( argStr, '"' ), ", " )
	
	for index, arg in ipairs( args ) do 
	
		arg = string.Trim( arg, ", \"" )
		table.insert( tbl_bloodswap, 1, arg )
		
	end
	
	bloodswap:SetString( table.concat( tbl_bloodswap, ", " ) )
	
end, function( cmd, argStr, args ) 

	local options = {}
	local mdl_npc = { "npc_", "models/" }
	
	for index, pre in ipairs( mdl_npc ) do
	
		local args_tbl = string.Split( argStr, " " )
	
		if ( string.StartsWith( mdl_npc[ index ], string.Trim( string.TrimRight( args_tbl[ #args_tbl ] ) ) ) ) then
		
			table.insert( options, 1, pre )
			
		end
		
	end
	
	return options
	
end , "Add a NPC class, model, or even Nextbot class to the 'blood-swap' list." )

concommand.Add( "cl_gibbing_bloodswap_list_add", function( ply, cmd, args, argStr )
	
	local tbl_bloodswap = string.Split( cl_bloodswap:GetString(), ", " )
	local args_tbl = string.Split( string.Trim( argStr, '"' ), ", " )
	
	for index, arg in ipairs( args ) do 
	
		arg = string.Trim( arg, ", \"" )
		table.insert( tbl_bloodswap, 1, arg )
		
	end
	
	cl_bloodswap:SetString( table.concat( tbl_bloodswap, ", " ) )
	
end, function( cmd, argStr, args ) 

	local options = {}
	local mdl_npc = { "npc_", "models/" }
	
	for index, pre in ipairs( mdl_npc ) do
	
		local args_tbl = string.Split( argStr, " " )
	
		if ( string.StartsWith( mdl_npc[ index ], string.Trim( string.TrimRight( args_tbl[ #args_tbl ] ) ) ) ) then
		
			table.insert( options, 1, pre )
			
		end
		
	end
	
	return options
	
end , "Add a NPC class, model, or even Nextbot class to the client 'blood-swap' list." )

concommand.Add( "gibbing_bloodswap_list_remove", function( ply, cmd, args, argStr )

	if ( !ply:IsAdmin() ) then return end
	
	local tbl_bloodswap = string.Split( bloodswap:GetString(), ", " )
	local target_keys = {}
	local args_tbl = string.Split( string.Trim( argStr, '"' ), " " )
	
	for index, arg in ipairs( args ) do
		
		arg = string.Trim( arg, ", \"" )
		
		if ( table.HasValue( tbl_bloodswap, string.Trim( arg, ", " ) ) ) then
		
			table.insert( target_keys, 1, string.Trim( arg, ", " ) )
		
		end
		
	end
	
	for index, key in ipairs( target_keys ) do
	
		table.RemoveByValue( tbl_bloodswap, key )
		
	end
	
	bloodswap:SetString( table.concat( tbl_bloodswap, ", " ) )
	
end, function( cmd, argStr, args ) 

	local options = {}
	local tbl_bloodswap = string.Split( bloodswap:GetString(), ", " )
	local args_tbl = string.Split( argStr, " " )
	
	for index, entry in ipairs( tbl_bloodswap ) do
	
		if ( string.StartsWith( tbl_bloodswap[ index ], string.Trim( string.TrimRight( args_tbl[ #args_tbl ] ) ) ) == true ) then
		
			table.insert( options, 1, tbl_bloodswap[ index ] )
			
		end
		
	end
	
	return options
	
end, "Remove an item from the 'blood-swap' list." )

concommand.Add( "cl_gibbing_bloodswap_list_remove", function( ply, cmd, args, argStr )
	
	local tbl_bloodswap = string.Split( cl_bloodswap:GetString(), ", " )
	local target_keys = {}
	local args_tbl = string.Split( string.Trim( argStr, '"' ), " " )
	
	for index, arg in ipairs( args ) do
		
		arg = string.Trim( arg, ", \"" )
		
		if ( table.HasValue( tbl_bloodswap, string.Trim( arg, ", " ) ) ) then
		
			table.insert( target_keys, 1, string.Trim( arg, ", " ) )
		
		end
		
	end
	
	for index, key in ipairs( target_keys ) do
	
		table.RemoveByValue( tbl_bloodswap, key )
		
	end
	
	cl_bloodswap:SetString( table.concat( tbl_bloodswap, ", " ) )
	
end, function( cmd, argStr, args ) 

	local options = {}
	local tbl_bloodswap = string.Split( cl_bloodswap:GetString(), ", " )
	local args_tbl = string.Split( argStr, " " )
	
	for index, entry in ipairs( tbl_bloodswap ) do
	
		if ( string.StartsWith( tbl_bloodswap[ index ], string.Trim( string.TrimRight( args_tbl[ #args_tbl ] ) ) ) == true ) then
		
			table.insert( options, 1, tbl_bloodswap[ index ] )
			
		end
		
	end
	
	return options
	
end, "Remove an item from the client 'blood-swap' list." )

concommand.Add( "gibbing_bloodswap_list_print", function()

	local tbl_bloodswap = string.Split( bloodswap:GetString(), ", " )
	PrintTable( tbl_bloodswap )
	
end, nil, "Prints the 'blood-swap' list to the console" )

concommand.Add( "cl_gibbing_bloodswap_list_print", function()

	local tbl_bloodswap = string.Split( cl_bloodswap:GetString(), ", " )
	PrintTable( tbl_bloodswap )
	
end, nil, "Prints the client 'blood-swap' list to the console" )

if not CLIENT then return end

concommand.Add( "gibbing_open_blacklist_menu", function( ply )

	if ( !ply:IsAdmin() ) then return end

	local frame = vgui.Create( "DFrame" )
	frame:SetSize( 480, 480 )
	frame:Center()
	frame:MakePopup()
	frame:SetTitle( "Blacklist Menu" )
	
	local list = vgui.Create( "DListView", frame )
	list:AddColumn( "Entries" )
	list:SetSize( 240, 437 )
	list:SetPos( 0, 43 )
	
	for index, entry in ipairs( string.Split( blacklist:GetString(), ", " ) ) do
	
		list:AddLine( entry )
		
	end
	
	local text2 = vgui.Create( "DTextEntry", frame )
	text2:SetPos( 0, 24 )
	text2:SetSize( 480, 19 )
	text2:SetConVar( "gibbing_internal_ra" )
	text2:SetTooltip( [[You can supply multiple entries by seperating them with commas, for example;
	a, b, c, d, e would add each a, b, c, d, and e as their own entry- the same also applies to 
	the remove button, so entering a, b, c, d, e and clicking the remove button would remove each
	of them.]] )
	
	local add = vgui.Create( "DButton", frame )
	add:SetConsoleCommand( "gibbing_blacklist_add", text:GetString() )
	add:SetPos( 240, 43 )
	add:SetSize( 240, 218 )
	add:SetText( "Add Entry" )
	
	local rmv = vgui.Create( "DButton", frame )
	rmv:SetConsoleCommand( "gibbing_blacklist_remove", text:GetString() )
	rmv:SetPos( 240, 261 )
	rmv:SetSize( 240, 219 )
	rmv:SetText( "Remove Entry" )
	
	hook.Add( "Think", "UpdateList", function()
	
		if ( !list:IsVisible() ) then return end
	
		rmv:SetConsoleCommand( "gibbing_blacklist_remove", text:GetString() )
		add:SetConsoleCommand( "gibbing_blacklist_add", text:GetString() )
	
		for index, line in ipairs( list:GetLines() ) do list:RemoveLine( index ) end
		for index, entry in ipairs( string.Split( blacklist:GetString(), ", " ) ) do list:AddLine( entry ) end
	
	end )
	
end, nil, "Opens the somewhat easy to use blacklist menu." )

concommand.Add( "cl_gibbing_open_blacklist_menu", function( ply )

	local frame = vgui.Create( "DFrame" )
	frame:SetSize( 480, 480 )
	frame:Center()
	frame:MakePopup()
	frame:SetTitle( "Client Blacklist Menu" )
	
	local list = vgui.Create( "DListView", frame )
	list:AddColumn( "Entries" )
	list:SetSize( 240, 437 )
	list:SetPos( 0, 43 )
	
	for index, entry in ipairs( string.Split( cl_blacklist:GetString(), ", " ) ) do
	
		list:AddLine( entry )
		
	end
	
	local text2 = vgui.Create( "DTextEntry", frame )
	text2:SetPos( 0, 24 )
	text2:SetSize( 480, 19 )
	text2:SetConVar( "gibbing_internal_ra" )
	text2:SetTooltip( [[You can supply multiple entries by seperating them with commas, for example;
	a, b, c, d, e would add each a, b, c, d, and e as their own entry- the same also applies to 
	the remove button, so entering a, b, c, d, e and clicking the remove button would remove each
	of them.]] )
	
	local add = vgui.Create( "DButton", frame )
	add:SetConsoleCommand( "cl_gibbing_blacklist_add", text:GetString() )
	add:SetPos( 240, 43 )
	add:SetSize( 240, 218 )
	add:SetText( "Add Entry" )
	
	local rmv = vgui.Create( "DButton", frame )
	rmv:SetConsoleCommand( "cl_gibbing_blacklist_remove", text:GetString() )
	rmv:SetPos( 240, 261 )
	rmv:SetSize( 240, 219 )
	rmv:SetText( "Remove Entry" )
	
	hook.Add( "Think", "UpdateList", function()
	
		if ( !list:IsVisible() ) then return end
	
		rmv:SetConsoleCommand( "cl_gibbing_blacklist_remove", text:GetString() )
		add:SetConsoleCommand( "cl_gibbing_blacklist_add", text:GetString() )
	
		for index, line in ipairs( list:GetLines() ) do list:RemoveLine( index ) end
		for index, entry in ipairs( string.Split( cl_blacklist:GetString(), ", " ) ) do list:AddLine( entry ) end
	
	end )
	
end, nil, "Opens the somewhat easy to use client blacklist menu, an identical mirror to the server controls but instead for the client list." )

concommand.Add( "gibbing_open_bloodswap_menu", function( ply ) -- Yes I did just copy and paste the code from the blacklist, it's easier that way and they pretty much work the same way.

	if ( !ply:IsAdmin() ) then return end

	local frame = vgui.Create( "DFrame" )
	frame:SetSize( 480, 480 )
	frame:Center()
	frame:MakePopup()
	frame:SetTitle( "Blood-Swap Menu" )
	
	local list = vgui.Create( "DListView", frame )
	list:AddColumn( "Entries" )
	list:SetSize( 240, 437 )
	list:SetPos( 0, 43 )
	
	for index, entry in ipairs( string.Split( bloodswap:GetString(), ", " ) ) do
	
		list:AddLine( entry )
		
	end
	
	local text2 = vgui.Create( "DTextEntry", frame )
	text2:SetPos( 0, 24 )
	text2:SetSize( 480, 19 )
	text2:SetConVar( "gibbing_internal_ra" )
	text2:SetTooltip( [[You can supply multiple entries by seperating them with commas, for example;
	a, b, c, d, e would add each a, b, c, d, and e as their own entry- the same also applies to 
	the remove button, so entering a, b, c, d, e and clicking the remove button would remove each
	of them.]] )
	
	local add = vgui.Create( "DButton", frame )
	add:SetConsoleCommand( "gibbing_bloodswap_list_add", text:GetString() )
	add:SetPos( 240, 43 )
	add:SetSize( 240, 218 )
	add:SetText( "Add Entry" )
	
	local rmv = vgui.Create( "DButton", frame )
	rmv:SetConsoleCommand( "gibbing_bloodswap_list_remove", text:GetString() )
	rmv:SetPos( 240, 261 )
	rmv:SetSize( 240, 219 )
	rmv:SetText( "Remove Entry" )
	
	hook.Add( "Think", "UpdateList", function()
	
		if ( !list:IsVisible() ) then return end
	
		rmv:SetConsoleCommand( "gibbing_bloodswap_list_remove", text:GetString() )
		add:SetConsoleCommand( "gibbing_bloodswap_list_add", text:GetString() )
	
		for index, line in ipairs( list:GetLines() ) do list:RemoveLine( index ) end
		for index, entry in ipairs( string.Split( bloodswap:GetString(), ", " ) ) do list:AddLine( entry ) end
	
	end )
	
end, nil, "Opens the blood-swap list menu, identical to use to the blacklist menu. ( It's code is literally the exact same )" )

concommand.Add( "cl_gibbing_open_bloodswap_menu", function( ply )

	local frame = vgui.Create( "DFrame" )
	frame:SetSize( 480, 480 )
	frame:Center()
	frame:MakePopup()
	frame:SetTitle( "Client Blood-Swap Menu" )
	
	local list = vgui.Create( "DListView", frame )
	list:AddColumn( "Entries" )
	list:SetSize( 240, 437 )
	list:SetPos( 0, 43 )
	
	for index, entry in ipairs( string.Split( cl_bloodswap:GetString(), ", " ) ) do
	
		list:AddLine( entry )
		
	end
	
	local text2 = vgui.Create( "DTextEntry", frame )
	text2:SetPos( 0, 24 )
	text2:SetSize( 480, 19 )
	text2:SetConVar( "gibbing_internal_ra" )
	text2:SetTooltip( [[You can supply multiple entries by seperating them with commas, for example;
	a, b, c, d, e would add each a, b, c, d, and e as their own entry- the same also applies to 
	the remove button, so entering a, b, c, d, e and clicking the remove button would remove each
	of them.]] )
	
	local add = vgui.Create( "DButton", frame )
	add:SetConsoleCommand( "cl_gibbing_bloodswap_list_add", text:GetString() )
	add:SetPos( 240, 43 )
	add:SetSize( 240, 218 )
	add:SetText( "Add Entry" )
	
	local rmv = vgui.Create( "DButton", frame )
	rmv:SetConsoleCommand( "cl_gibbing_bloodswap_list_remove", text:GetString() )
	rmv:SetPos( 240, 261 )
	rmv:SetSize( 240, 219 )
	rmv:SetText( "Remove Entry" )
	
	hook.Add( "Think", "UpdateList", function()
	
		if ( !list:IsVisible() ) then return end
	
		rmv:SetConsoleCommand( "cl_gibbing_bloodswap_list_remove", text:GetString() )
		add:SetConsoleCommand( "cl_gibbing_bloodswap_list_add", text:GetString() )
	
		for index, line in ipairs( list:GetLines() ) do list:RemoveLine( index ) end
		for index, entry in ipairs( string.Split( cl_bloodswap:GetString(), ", " ) ) do list:AddLine( entry ) end
	
	end )
	
end, nil, "Opens the client blood-swap list menu, identical to use to the client blacklist menu, and I guess also the non client one. ( It's code is literally the exact same )" )