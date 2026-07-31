 -- Welcome to the mess that is the code that runs the mod, enjoy your visit!
 -- The jank is a mixture of very old code from when I didn't know how to program as good with newer code, and the old code has been modified to be slightly better.

local ragdolls 		= {}
local cl_ragdolls	= {}
local gibs			= {}
local cl_gibs 		= {}

local queue				= {}
local next_dmg_reset	= 0
local check_spec_ents	= 0
local next_effect		= 0

local SPECTATE_SYNC_INTERVAL = 0.1

local function GetGibBloodType( entity )
	local blood_color = 0

	if ( IsValid( entity ) ) then
		local raw_blood_color = entity:GetBloodColor()
		blood_color = tonumber( raw_blood_color ) or 0
	end

	return math.Clamp( blood_color, 0, 1 )
end

local enabled 			= GetConVar( "gibbing_enabled" ):GetBool()
local server_rags		= GetConVar( "gibbing_serverside_player_ragdolls" ):GetBool()
local client_gibs		= GetConVar( "gibbing_clientsided_gibs" ):GetBool()
local blacklist 		= string.Split( GetConVar( "gibbing_blacklist" ):GetString(), ", " ) -- Some magic with strings allows us to store a table as a convar.
local bloodswap			= string.Split( GetConVar( "gibbing_bloodswap_list" ):GetString(), ", " )

local cl_enabled		= GetConVar( "cl_gibbing_enabled" ):GetBool()
local cl_indie			= GetConVar( "gibbing_independent_client_settings" ):GetBool()

local cl_blacklist		= string.Split( GetConVar( "cl_gibbing_blacklist" ):GetString(), ", " )
local cl_bloodswap		= string.Split( GetConVar( "cl_gibbing_bloodswap" ):GetString(), ", " )

hook.Add( "Think", "RefreshAndCheckStuff", function()

	enabled 		= GetConVar( "gibbing_enabled" ):GetBool()
	server_rags		= GetConVar( "gibbing_serverside_player_ragdolls" ):GetBool()
	client_gibs		= GetConVar( "gibbing_clientsided_gibs" ):GetBool()
	blacklist 		= string.Split( GetConVar( "gibbing_blacklist" ):GetString(), ", " )
	bloodswap		= string.Split( GetConVar( "gibbing_bloodswap_list" ):GetString(), ", " )
	
	cl_indie		= GetConVar( "gibbing_independent_client_settings" ):GetBool()

	if ( !enabled ) then return end
	
	if ( SERVER ) then
	
		local reset_delay 	= GetConVar( "gibbing_reset_delay" ):GetFloat()
		local despawn_time	= GetConVar( "gibbing_despawn_time" ):GetFloat()

		local markedkeys 		= {}
		local update_reset 		= false
		
		for index, ragdoll in ipairs( ragdolls ) do
		
			if ( IsValid( ragdoll ) && ragdoll:GetNWInt( "DmgTaken" ) > ragdoll:GetNWInt( "Health" ) ) then
				
				table.insert( markedkeys, 1, index )
				--[[
				We store the index in a table so we can remove it later and not mess up
				the loop.
				]]--
				if ( bit.band( ragdoll:GetNWInt( "Flags" ), GIB_ONFIRE ) == GIB_ONFIRE && !ragdoll:IsOnFire() ) then ragdoll:SetNWInt( "Flags", ragdoll:GetNWInt( "Flags" ) - GIB_ONFIRE )
				elseif ( bit.band( ragdoll:GetNWInt( "Flags"), GIB_ONFIRE ) ~= GIB_ONFIRE && ragdoll:IsOnFire() ) then ragdoll:SetNWInt( "Flags", ragdoll:GetNWInt( "Flags" ) + GIB_ONFIRE ) end
				
				if ( !client_gibs ) then
				
					local data 		= {}
					data.Entity 	= ragdoll
					data.Type		= ragdoll:GetNWInt( "Type" )
					data.Size		= ragdoll:GetNWFloat( "Volume" )
					data.Owner		= ragdoll:GetNWEntity( "Owner" )
					data.Flags		= ragdoll:GetNWInt( "Flags" ) -- Basically for modifying how the gibs look and behave.

					CreateGibs( data )
					
				else
				
					local data 		= {}
					data.Entity		= ragdoll
					data.Type		= ragdoll:GetNWInt( "Type" )
					data.Size		= ragdoll:GetNWFloat( "Volume" )
					data.Owner		= ragdoll:GetNWEntity( "Owner" )
					data.Flags		= ragdoll:GetNWInt( "Flags" )
					
					net.Start( "CreateClientGibSpray" )
					net.WriteBool( true )
					net.WriteTable( data )
					net.Broadcast()
				
				end 
				
			elseif ( !IsValid( ragdoll ) ) then
				-- We also mark indexes ( Indie?, Index?, Indexie??? What is the plural for index... ) that store a NULL entity for deletion.
				table.insert( markedkeys, 1, index )
				
			elseif ( next_dmg_reset < CurTime() ) then
			
				ragdoll:SetNWInt( "DmgTaken", 0 )
				update_reset = true
				
			end
			
		end
		if ( #markedkeys > 0 ) then for mark_index, key in ipairs( markedkeys ) do table.remove( ragdolls, key ) end markedkeys = {} end
		if ( update_reset ) then next_dmg_reset = CurTime() + reset_delay end
		
		for index, gib in ipairs( gibs ) do
		
			if ( !IsValid( gib ) ) then
				-- Just like the ragdoll list, we also dump useless gib list indexes into the trash.
				table.insert( markedkeys, 1, index )
	
			elseif ( gib:GetNWFloat( "BirthDate" ) + despawn_time < CurTime() ) then
				
				local time 	= GetConVar( "gibbing_gib_shrivel_time" ):GetFloat()
				local scale	= ( time - ( CurTime() - ( gib:GetNWFloat( "BirthDate" ) + despawn_time ) ) ) / time
				
				gib:ManipulateBoneScale( 0, Vector( scale, scale, scale ) )
				
				if ( scale <= 0 ) then
				
					gib:Remove()
					table.insert( markedkeys, 1, index )
					
				end
			
			end
			
		end
		if ( #markedkeys > 0 ) then
		
			for index, key in ipairs( markedkeys ) do table.remove( gibs, key ) end
			
			net.Start( "UpdateServerGibsList" )
			net.WriteTable( gibs )
			net.Broadcast()
			
		end
		
		if ( #queue > 0 ) then

			local net_data = queue[ #queue ]
		
			net.Start( "SendDMGInfo", true )
			net.WriteInt( net_data[ 1 ], 32 )
			net.WriteInt( net_data[ 2 ], 32 )
			net.WriteBool( net_data[ 3 ] )
			net.WriteBool( net_data[ 4 ] )
			net.WriteEntity( net_data[ 5 ] )
			net.Broadcast()
			
			table.remove( queue, #queue )
		
		end
	
	end
	
	if ( CLIENT ) then
	
		local effects_enabled	= GetConVar( "cl_gibbing_effects_enabled" ):GetBool()
		local frequency			= GetConVar( "cl_gibbing_blood_frequency" ):GetFloat()
		local fresh				= GetConVar( "cl_gibbing_fresh_time" ):GetFloat()
		local effect_dist		= GetConVar( "cl_gibbing_effect_distance" ):GetInt()
		local gibs_per_batch	= GetConVar( "cl_gibbing_gibs_per_batch" ):GetInt()
		local size_lengthifier	= GetConVar( "cl_gibbing_size_affects_fresh_time" ):GetBool()
		local sl_mult			= GetConVar( "cl_gibbing_size_aft_mult" ):GetFloat()
		
		local cvar_tbl	= {
		
			{ [ true ]	= GetConVar( "cl_gibbing_despawn_time" ):GetFloat(), 	[ false ]	= GetConVar( "gibbing_despawn_time" ):GetFloat()	},
			{ [ true ]	= GetConVar( "cl_gibbing_enabled" ):GetBool(), 			[ false ] 	= GetConVar( "gibbing_enabled" ):GetBool() 			},
			
			{ [ true ]	= GetConVar( "cl_gibbing_blacklist" ):GetString(),		[ false ]	= GetConVar( "gibbing_blacklist" ):GetString()		},
			{ [ true ]	= GetConVar( "cl_gibbing_bloodswap" ):GetString(),		[ false ]	= GetConVar( "gibbing_bloodswap_list" ):GetString()		}
		
		}
		
		local despawn_time		= cvar_tbl[ 1 ][ cl_indie ]
		cl_enabled				= cvar_tbl[ 2 ][ cl_indie ]
		cl_blacklist			= string.Split( cvar_tbl[ 3 ][ cl_indie ], ", " )
		cl_bloodswap			= string.Split( cvar_tbl[ 4 ][ cl_indie ], ", " )
		
		if ( !cl_enabled ) then return end
	
		local bloody_gibs 		= {}
		local cl_markedkeys		= {}
		
		for index, gib in ipairs( gibs ) do
		
			if ( IsValid( gib ) ) then
			
				local fresh_lengther = 1
		
				if ( size_lengthifier ) then
				
					fresh_lengther = gib:GetNWFloat( "Scale" ) / 2048 * sl_mult
					
					if ( fresh_lengther > 10 ) then fresh_lengther = 5 end

				end
		
				if ( !gib:GetNWBool( "Burnt" ) && !gib:GetNWBool( "Dissolving" ) && gib:GetNWBool( "Fleshy" ) && gib:GetNWFloat( "BirthDate" ) + fresh * fresh_lengther > CurTime() && LocalPlayer():EyePos():Distance( gib:GetPos() ) < effect_dist ) then

					table.insert( bloody_gibs, 1, { gib, true } )
					
				end
				
			end
			
		end
		
		for index, cl_gib in ipairs( cl_gibs ) do
		
			local fresh_lengther = 1
		
			if ( size_lengthifier ) then
			
				fresh_lengther = cl_gib:GetNWFloat( "Scale" ) / 2048 * sl_mult
			
				if ( fresh_lengther > 10 ) then fresh_lengther = 5 end
			
			end
			
			if ( !IsValid( cl_gib ) ) then
			
				table.insert( cl_markedkeys, 1, index )
			
			continue elseif ( !cl_gib:GetNWBool( "Burnt" ) && cl_gib:GetNWBool( "Fleshy" ) && cl_gib:GetNWFloat( "BirthDate" ) + fresh * fresh_lengther > CurTime() && LocalPlayer():EyePos():Distance( cl_gib:GetPos() ) < effect_dist ) then
				
				table.insert( bloody_gibs, 1, { cl_gib, false } )
				
			end
			
			if ( cl_gib:GetNWFloat( "BirthDate" ) + despawn_time < CurTime() ) then
			
				local cvar_tbl2 = {
				
					[ true ]	= GetConVar( "cl_gibbing_gib_shrivel_time" ):GetFloat(),
					[ false ]	= GetConVar( "gibbing_gib_shrivel_time" ):GetFloat()
				
				}
				
				local time 	= cvar_tbl2[ cl_indie ]
				local scale	= ( time - ( CurTime() - ( cl_gib:GetNWFloat( "BirthDate" ) + despawn_time ) ) ) / time
				
				cl_gib:GetNWEntity( "PartnerModel" ):ManipulateBoneScale( 0, Vector( scale, scale, scale ) )
				
				if ( scale <= 0 ) then
				
					cl_gib:Remove()
					table.insert( cl_markedkeys, 1, index )
					
				end
			
			elseif ( cl_gib:GetNWFloat( "BirthDate" ) + 0.01 > CurTime() ) then
			
				local phys = cl_gib:GetPhysicsObject()
				
				phys:EnableMotion( true )
				phys:ApplyForceCenter( cl_gib:GetNWVector( "Velocity" ) )
				phys:ApplyTorqueCenter( cl_gib:GetNWVector( "Torque" ) )
			
			end
			
			if ( cl_gib:GetNWBool( "Spectate" )
				&& CurTime() >= ( cl_gib.DMBNextSpectateSyncAt or 0 ) ) then
			
				local spec_ent	= cl_gib:GetNWEntity( "PartnerSpecEnt" )

				if ( IsValid( spec_ent ) ) then
					cl_gib.DMBNextSpectateSyncAt = CurTime() + SPECTATE_SYNC_INTERVAL
					net.Start( "ClientSpectateStuff" )
					net.WriteVector( cl_gib:WorldSpaceCenter() )
					net.WriteEntity( spec_ent )
					net.SendToServer()
				end
			
			end
		
		end
		
		for index, key in ipairs( cl_markedkeys ) do table.remove( cl_gibs, key ) end
		
		if ( next_effect < CurTime() && effects_enabled ) then
		
			for key, value in ipairs( bloody_gibs ) do

				local gib 			= value[ 1 ]
				local server		= value[ 2 ]

				local scale			= nil
				if ( server ) then 
					
					scale = gib:GetModelScale() 
					
				else 
				
					scale = gib:GetNWEntity( "PartnerModel" ):GetModelScale() 
					
				end
				
				local blood 		= gib:GetNWInt( "Blood" )
				local blood_colour 	= 0
				if ( blood > 0 ) then blood_colour = 1 end
				
				local vPoint		= gib:WorldSpaceCenter()
				local effectdata	= EffectData()
				
				effectdata:SetColor( blood_colour )
				effectdata:SetOrigin( vPoint )
				effectdata:SetNormal( Vector( 0, 0, 0 ) )
				effectdata:SetFlags( 4 )
				effectdata:SetScale( scale * 2.2 )
				effectdata:SetEntity( gib )
				
				util.Effect( "bloodspray", effectdata )
				
			end
			
			local a = math.ceil( #bloody_gibs / gibs_per_batch )
			local b = frequency / a
			local c = 1 / b
			
			next_effect = CurTime() + c
			
		end
		
		if ( check_spec_ents < CurTime() ) then
		
			for index, ent in ents.Iterator() do
			
				if ( ent:GetClass() ~= "sent_spectate" ) then continue end
				if ( !ent.Client ) then continue end
				
				local assigned = false
				for index, cl_gib in ipairs( cl_gibs ) do if ( cl_gib:GetNWEntity( "PartnerSpecEnt" ) == ent ) then assigned = true break end end
				if ( assigned ) then continue end
		
				net.Start( "RemoveSpecEnt" )
				net.WriteEntity( ent )
				net.SendToServer()
			
			end
			
			check_spec_ents = CurTime() + 0.5
		
		end
		
	end
	
end )

hook.Add( "RequestGibTable", "ReturnGibTable", function()

	if ( SERVER ) then
	
		return gibs
		
	elseif ( CLIENT ) then
	
		return cl_gibs
	
	end

end )

net.Receive( "RemovePlayerRagdoll", function()

	net.ReadEntity():Remove()

end )

hook.Add( "PlayerSpawn", "UnspectateEntity", function( ply, trans )

	if ( !enabled ) then ply:SetShouldServerRagdoll( false ) return end

	ply:SetShouldServerRagdoll( server_rags )
	
	local vanilla_rags		= GetConVar( "gibbing_vanilla_player_rags" ):GetBool()
	local why_name_so_long	= GetConVar( "gibbing_player_respawn_gibs_despawn" ):GetBool()

	ply:UnSpectate()
	
	if ( vanilla_rags ) then 
	
		for index, ragdoll in ipairs( ragdolls ) do
		
			if ( ragdoll:GetNWEntity( "Owner" ) == ply ) then
			
				ragdoll:Remove()
				table.remove( ragdolls, index )
				
			break end
		
		end
		
	end
	
	if ( why_name_so_long ) then
	
		local marked_keys = {}
		
		for index, gib in ipairs( gibs ) do
		
			if ( gib:GetNWEntity( "OwnerOrigin" ) == ply ) then
			
				gib:Remove()
				table.insert( marked_keys, 1, index )
			
			end
		
		end
		
		for index, key in ipairs( marked_keys ) do table.remove( gibs, key ) end
		
		net.Start( "UpdateServerGibsList" )
		net.WriteTable( gibs )
		net.Broadcast()
		
	end
	
	net.Start( "RemoveClientPlayerGibs" )
	net.WritePlayer( ply )
	net.Broadcast()

end )

net.Receive( "RemoveClientPlayerGibs", function( length )

	local cvar_tbl = {
	
		[ true ]	= GetConVar( "cl_gibbing_player_respawn_gibs_despawn" ):GetBool(),
		[ false ]	= GetConVar( "gibbing_player_respawn_gibs_despawn" ):GetBool()
	
	}

	local cl_why_name_so_long = cvar_tbl[ cl_indie ]
	
	if ( !cl_why_name_so_long || !cl_enabled ) then return end

	local ply = net.ReadPlayer()

	local marked_keys = {}
	
	for index, gib in ipairs( cl_gibs ) do
	
		if ( gib:GetNWEntity( "OwnerOrigin" ) == ply ) then
		
			gib:Remove()
			table.insert( marked_keys, 1, index )
		
		end
	
	end
	
	for index, key in ipairs( marked_keys ) do table.remove( cl_gibs, key ) end

end )

net.Receive( "UpdateServerGibsList",  function( length )

	local temp_gibs = net.ReadTable()
	table.CopyFromTo( temp_gibs, gibs )

end )

hook.Add( "PostEntityGibbed", "SpectateGib", function( new_gibs, data ) -- I found a use for my own hook, yay!

	if ( !SERVER ) then return end
	
	local owner = data.Owner

	if ( !owner:IsPlayer() || !enabled ) then return end
	
	local spec_ent = ents.Create( "sent_spectate" )
	
	spec_ent:SetPos( new_gibs[ 1 ]:WorldSpaceCenter() )
	spec_ent:SetParent( new_gibs[ 1 ] )
	spec_ent:Spawn()
	
	owner:SpectateEntity( spec_ent )

end )

hook.Add( "ClientPostEntityGibbed", "SpectateClientGib", function( new_gibs, data )

	if ( !CLIENT ) then return end

	local owner = data.Owner
	
	if ( !owner:IsPlayer() || owner ~= LocalPlayer() ) then return end
	
	local spec_gib 	= new_gibs[ 1 ]
	local spec_pos	= spec_gib:WorldSpaceCenter()
	spec_gib:SetNWBool( "Spectate", true )
	
	net.Start( "InitClientSpec" )
	net.WriteVector( spec_pos )
	net.WritePlayer( owner )
	net.SendToServer()

end )

net.Receive( "InitClientSpec", function( length, player )

	if ( SERVER ) then

		local pos 	= net.ReadVector()
		local owner = net.ReadPlayer()

		if ( !IsValid( player ) || owner ~= player || owner:Alive() ) then return end

		local spec_ent = ents.Create( "sent_spectate" )
		if ( !IsValid( spec_ent ) ) then return end
		
		spec_ent.Client 		= true
		spec_ent.AssignedPos	= pos
		spec_ent.DMBSpectatingPlayer = player
		spec_ent:Spawn()
		
		owner:Spectate( OBS_MODE_CHASE )
		owner:SpectateEntity( spec_ent )
		
		net.Start( "InitClientSpec" )
		net.WriteEntity( spec_ent )
		net.Send( player )
		
	elseif ( CLIENT ) then 
	
		local spec_ent 		= net.ReadEntity()
		local target_gib	= NULL
		
		for index, cl_gib in ipairs( cl_gibs ) do
		
			if ( cl_gib:GetNWBool( "Spectate" ) && !cl_gib:GetNWEntity( "PartnerSpecEnt" ):IsValid() ) then target_gib = cl_gib break end
		
		end
		
		if ( IsValid( target_gib ) && IsValid( spec_ent ) ) then
			target_gib:SetNWEntity( "PartnerSpecEnt", spec_ent )
		end
		
	end

end )

net.Receive( "ClientSpectateStuff", function( length, player )

	local new_pos 	= net.ReadVector()
	local ent		= net.ReadEntity()

	if ( !IsValid( ent )
		|| ent:GetClass() ~= "sent_spectate"
		|| !ent.Client
		|| ent.DMBSpectatingPlayer ~= player ) then return end

	ent.AssignedPos = new_pos

end )

net.Receive( "RemoveSpecEnt", function( length, player )

	local ent = net.ReadEntity()
	if ( !IsValid( ent )
		|| ent:GetClass() ~= "sent_spectate"
		|| !ent.Client
		|| ent.DMBSpectatingPlayer ~= player ) then return end

	ent:Remove()
	
end )

net.Receive( "ClearClientGibs", function( length )

	while ( #cl_gibs > 0 ) do
	
		local length 	= #cl_gibs
		local ent 		= cl_gibs[ #cl_gibs ]
		
		if ( !IsValid( ent ) ) then table.remove( cl_gibs, length )
		else
		
			ent:Remove() 
			table.remove( cl_gibs, length )
			
		end
		
	end

end )

hook.Add( "OnNPCKilled", "GibGodcrab", function( npc )
	
	if ( npc:GetClass() == "terminator_nextbot_zambiebiggerheadcrab" && enabled ) then
	
		if ( !client_gibs ) then
	
			local data 		= {}
			data.Entity		= npc
			data.Type		= GetGibBloodType( npc )
			data.Size		= 1000000
			data.Owner		= npc
			data.Flags		= 0
		
			CreateGibs( data )
			
		else
		
			local data 		= {}
			data.Entity		= npc
			data.Type		= GetGibBloodType( npc )
			data.Size		= 1000000
			data.Owner		= npc
			data.Flags		= 0
			
			net.Start( "CreateClientGibSpray" )
			net.WriteBool( true )
			net.WriteTable( data )
			net.Broadcast()
		
		end
	
	end

end )

hook.Add( "EntityTakeDamage", "DamageDetection", function( target, dmginfo )

	if ( !enabled ) then return end
	
	local explosions 	= GetConVar( "gibbing_explosions_only" ):GetBool()

	local dmg			= dmginfo:GetDamage()
	local dmg_type		= dmginfo:GetDamageType()
	local entity		= target
	local dissolving	= false
	local burn 			= false
	local xplosive	 	= true
	local ply_suicide	= false
	
	if ( dmginfo:GetDamageCustom() == 1 ) then ply_suicide = true end

	if ( !dmginfo:IsExplosionDamage() ) then xplosive = false if ( explosions && !ply_suicide ) then dmg = 0 end
	elseif ( dmginfo:IsDamageType( DMG_BURN ) ) then burn = true
	elseif ( dmginfo:IsDamageType( math.IntToBin( DMG_CRUSH ) ) && entity:IsRagdoll() ) then dmg = dmg / 8 end
	
	if ( target:Health() < 1 ) then
	
		local nw_info = {
		
			dmg,
			dmg_type,
			dissolving,
			burn,
			target
		
		}
		
		table.insert( queue, #queue + 1, nw_info )
		
	end
	
	net.Start( "SendDMGInfo" )
	net.WriteInt( dmginfo:GetDamage(), 32 )
	net.WriteInt( dmg_type, 32 )
	net.WriteBool( dissolving )
	net.WriteBool( burn )
	net.WriteBool( xplosive )
	net.WriteEntity( target )
	net.WriteBool( ply_suicide )
	net.Broadcast()
	
	if ( entity:IsRagdoll() ) then
	
		for index, ragdoll in ipairs( ragdolls ) do
		
			if ( ragdoll == entity ) then ragdoll:SetNWInt( "DmgTaken", ragdoll:GetNWInt( "DmgTaken" ) + dmg ) break end
			
		end
		
	end
	
	hook.Add( "CreateEntityRagdoll", "CreateRagdollInfo", function( owner, ragdoll ) -- Hook nesting allows you to get the values of other hooks while keeping variables local.
	
		local health_mult 	= GetConVar( "gibbing_health_mult" ):GetFloat()
		local min_health	= GetConVar( "gibbing_min_health" ):GetInt()
		local health_type	= GetConVar( "gibbing_health_type" ):GetInt()
		local fixed_health	= GetConVar( "gibbing_fixed_health" ):GetInt()
		local gibbable_plys	= GetConVar( "gibbing_players_are_gibbable" ):GetBool()
	
		local owner_class 	= owner:GetClass()
		local model			= ragdoll:GetModel()
		
		local health 	= 0
		local vol		= nil
		local type		= GetGibBloodType( owner )
		
		if ( ragdoll:IsFlagSet( FL_DISSOLVING ) ) then
		
			dissolving = true
		
		end
		
		if ( owner:IsPlayer() ) then
			-- Make the player spectate their death ragdoll like in the base game
			owner:Spectate( OBS_MODE_CHASE )
			owner:SpectateEntity( ragdoll )
			
		end
		
		local flags_tbl	= { -- This one too.
		
			[ GIB_TERMINATOR ] 	= owner:GetModel() == "models/terminator/player/arnold/arnold.mdl",
			[ GIB_ONFIRE ]		= owner:IsOnFire() || burn,
			[ GIB_DISSOLVING ]	= dissolving
			
		}
		
		local cangib 		= true
		if ( table.HasValue( blacklist, owner_class ) || table.HasValue( blacklist, model ) || ( owner:IsPlayer() && !gibbable_plys ) ) then cangib = false end
		if ( table.HasValue( bloodswap, owner_class ) || table.HasValue( bloodswap, model ) ) then type = bit.bnot( type + 2 ^ 32 - 2 ) end
		
		if ( !cangib || !enabled ) then return end
		
		if ( !owner:GetPhysicsObject():IsValid() ) then
		
			ragdoll:ClearPoseParameters()
			vol = ragdoll:GetPhysicsObject():GetVolume()
			
		else vol = owner:GetPhysicsObject():GetVolume() / 24 end
		
		local health_types = { -- This table helps us prevent a bunch of 'if' statements, since its indexes and their values are inline with the convar.
		
			owner:GetMaxHealth() * health_mult,
			vol / 16 * health_mult,
			vol ^ 0.3333 * health_mult * 4,
			fixed_health
			
		}
		
		health = math.floor( 1 * health_types[ health_type ] )
		if ( health < min_health && health_type ~= 4 ) then health = min_health end
		
		local flags = {}
		for var, condition in pairs( flags_tbl ) do
		
			if ( condition ) then table.insert( flags, 1, var ) end
			
		end
		
		local bit_flags = bit.bor( 0, unpack( flags ) )
		
		if ( dmg > health ) then
		
			if ( !client_gibs ) then
		
				local data 		= {}
				data.Entity		= ragdoll
				data.Type		= type
				data.Size		= vol
				data.Owner		= owner
				data.Flags		= bit_flags
			
				CreateGibs( data )
				
			else 
			
				local data 		= {}
				data.Entity		= ragdoll
				data.Type		= type
				data.Size		= vol
				data.Owner		= owner
				data.Flags		= bit_flags
				
				net.Start( "CreateClientGibSpray" )
				net.WriteBool( true )
				net.WriteTable( data )
				net.Broadcast()
				
			end
			
		else
		
			ragdoll:SetNWInt( "DmgTaken", dmg )
			ragdoll:SetNWInt( "Health", health )
			ragdoll:SetNWInt( "Type", type )
			ragdoll:SetNWString( "OwnerClass", owner_class )
			ragdoll:SetNWFloat( "Volume", vol )
			ragdoll:SetNWEntity( "Owner", owner )
			ragdoll:SetNWInt( "Flags", bit_flags )
		
			table.insert( ragdolls, 1, ragdoll )
			
		end
		
		dmg 		= 0
		dmg_type 	= nil
		
	end )
	
end )

hook.Add( "CreateClientsideRagdoll", "GibClientRagdoll", function( owner, ragdoll )

	if ( ( server_rags && owner:IsPlayer() ) || !cl_enabled ) then return end
	
	local cvar_tbl = {
	
		{ [ true ] = GetConVar( "cl_gibbing_health_mult" ):GetFloat(), 			[ false ] = GetConVar( "gibbing_health_mult" ):GetFloat() 			},
		{ [ true ] = GetConVar( "cl_gibbing_min_health" ):GetFloat(), 			[ false ] = GetConVar( "gibbing_min_health" ):GetFloat() 			},
		{ [ true ] = GetConVar( "cl_gibbing_health_type" ):GetFloat(), 			[ false ] = GetConVar( "gibbing_health_type" ):GetFloat() 			},
		{ [ true ] = GetConVar( "cl_gibbing_fixed_health" ):GetFloat(), 		[ false ] = GetConVar( "gibbing_fixed_health" ):GetFloat() 			}
	
	}
	
	local health_mult	= cvar_tbl[ 1 ][ cl_indie ]
	local min_health	= cvar_tbl[ 2 ][ cl_indie ]
	local health_type	= cvar_tbl[ 3 ][ cl_indie ]
	local fixed_health	= cvar_tbl[ 4 ][ cl_indie ]
	
	local owner_class 	= owner:GetClass()
	local model			= ragdoll:GetModel()
	
	if ( owner_class == "raggib" ) then return end
	
	local health 	= 0
	local vol		= nil
	local type		= GetGibBloodType( owner )
	
	local flags_tbl	= {
	
		[ GIB_TERMINATOR ] 	= owner:GetModel() == "models/terminator/player/arnold/arnold.mdl",
		[ GIB_ONFIRE ]		= owner:IsOnFire(),
		[ GIB_DISSOLVING ]	= nw_dissolve
		
	}
	
	local cangib 		= true
	if ( table.HasValue( blacklist, owner_class ) || table.HasValue( cl_blacklist, model ) ) then cangib = false end
	if ( table.HasValue( bloodswap, owner_class ) || table.HasValue( cl_bloodswap, model ) ) then type = bit.bnot( type + 2 ^ 32 - 2 ) end
	
	if ( !cangib ) then return end
	
	if ( !owner:GetPhysicsObject():IsValid() ) then
	
		ragdoll:ClearPoseParameters()
		vol = ragdoll:GetPhysicsObject():GetVolume()
		
	else vol = owner:GetPhysicsObject():GetVolume() / 24 end
	
	local health_types = {
	
		owner:GetMaxHealth() * health_mult,
		vol / 16 * health_mult,
		vol ^ 0.3333 * health_mult * 4,
		fixed_health
		
	}
	
	health = math.floor( 1 * health_types[ health_type ] )
	if ( health < min_health && health_type ~= 4 ) then health = min_health end
	
	local flags = {}
	for var, condition in pairs( flags_tbl ) do
	
		if ( condition ) then table.insert( flags, 1, var ) end
		
	end
	
	local bit_flags = bit.bor( 0, unpack( flags ) )
	
	ragdoll:SetNWInt( "Type", type )
	ragdoll:SetNWInt( "Health", health )
	ragdoll:SetNWFloat( "Size", vol )
	ragdoll:SetNWEntity( "Owner", owner )
	ragdoll:SetNWInt( "Flags", bit_flags )
	
	table.insert( cl_ragdolls, 1, ragdoll )
	
end )

net.Receive( "CreateClientGibSpray", function()

	local gibs = net.ReadBool()
	
	if ( gibs ) then
	
		local data = net.ReadTable()
		
		CreateClientGibs( data, cl_gibs, true )
	
	elseif ( !gibs ) then
	
		local effectdata = EffectData()
	
		local dir 		= net.ReadNormal()
		local origin	= net.ReadVector()
		local scale		= net.ReadFloat()
		local colour 	= net.ReadInt( 2 )
		
		effectdata:SetScale( scale )
		effectdata:SetFlags( 7 )
		effectdata:SetColor( colour )
		effectdata:SetOrigin( origin )
		effectdata:SetNormal( dir )
	
		util.Effect( "bloodspray", effectdata )
	
	end

end )

net.Receive( "SendDMGInfo", function( length )

	local nw_dmg 		= net.ReadInt( 32 )
	local nw_type		= net.ReadInt( 32 )
	local nw_dissolve	= net.ReadBool()
	local nw_burn		= net.ReadBool()
	local nw_xplosive	= net.ReadBool()
	local nw_entity		= net.ReadEntity()
	local nw_suicide	= net.ReadBool()
	
	local cvar_tbl = {
	
		{ [ true ]	= GetConVar( "cl_gibbing_explosions_only" ):GetBool(), 		[ false ]	= GetConVar( "gibbing_explosions_only" ):GetBool() 		},
		{ [ true ]	= GetConVar( "cl_gibbing_players_are_gibbable" ):GetBool(),	[ false ]	= GetConVar( "gibbing_players_are_gibbable" ):GetBool() }
	
	}
	
	local explosions_only 	= cvar_tbl[ 1 ][ cl_indie ]
	local plys_gibbable		= cvar_tbl[ 2 ][ cl_indie ]
	
	if ( ( ( explosions_only && !nw_xplosive ) && !nw_suicide ) || !cl_enabled || ( ( nw_entity:IsPlayer() && !plys_gibbable ) && !nw_suicide ) ) then return end
	
	for index, ragdoll in ipairs( cl_ragdolls ) do
	
		if ( !ragdoll:IsValid() ) then continue end
		if ( !nw_entity:IsValid() || !ragdoll:GetNWEntity( "Owner" ):IsValid() ) then continue end
	
		if ( nw_entity == ragdoll:GetNWEntity( "Owner" ) && nw_dmg >= ragdoll:GetNWInt( "Health" ) ) then
		
			local data = {}
			data.Entity		= ragdoll
			data.Type		= ragdoll:GetNWInt( "Type" )
			data.Size		= ragdoll:GetNWFloat( "Size" )
			data.Owner		= nw_entity
			data.Flags		= ragdoll:GetNWInt( "Flags" )
			
			CreateClientGibs( data, cl_gibs )
		
			table.remove( cl_ragdolls, index )
		
		break end
	
	end
	
end )

hook.Add( "PlayerSpawnedRagdoll", "SandboxRagdoll", function( ply, model, ent )
	-- I consider this block to be the bottom of the drawer just collecting dust as I don't pay much attention to it.
	local sndbx_health	= GetConVar( "gibbing_sandbox_health" ):GetInt()
	local sandbx_rags	= GetConVar( "gibbing_sandbox_ragdolls_gibbable" ):GetBool()
	local cangib 		= true
	if ( table.HasValue( blacklist, model ) ) then cangib = false end
	
	if ( !enabled || !cangib || !sandbx_rags ) then return end

	local health 	= 0
	local vol		= ent:GetPhysicsObject():GetVolume()
	local blood 	= 1
	if ( ent:GetMaterialType() == 70 ) then blood = 0 end
	
	if ( table.HasValue( bloodswap, model ) ) then blood = bit.bnot( blood + 2 ^ 32 - 2 ) end
	
	health = sndbx_health
	
	local ragdoll = ent

	ragdoll:SetNWInt( "Health", health )		
	ragdoll:SetNWInt( "DmgTaken", 0 )
	ragdoll:SetNWInt( "Type", blood )
	ragdoll:SetNWString( "OwnerClass", nil )
	ragdoll:SetNWFloat( "Volume", vol )
	ragdoll:SetNWEntity( "Owner", ent )
	ragdoll:SetNWInt( "Flags", 0 )

	table.insert( ragdolls, 1, ragdoll )

end )

 -- Congratualtions!! You hit the bottom of the jankwell!!