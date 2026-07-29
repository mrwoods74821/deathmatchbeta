local t_resized = false

function CreateClientGibs( data, ent_table, server_ragdoll )

	-- This is pretty much a mirror of the serversided version, just adjusted slightly. If some parts seem copy-pasted from the server function that probably means it is, 'cause I ain't writing all this again.
	local cl_indie		= GetConVar( "gibbing_independent_client_settings" ):GetBool()
	local cvar_tbl = { -- agohafpoihaihfagbapifhapihfaohfoi;ahilgvaougbfa
	
		{ [ true ] = GetConVar( "cl_gibbing_max_gibs" ):GetInt(), 					[ false ] = GetConVar( "gibbing_max_gibs" ):GetInt() 					},
		{ [ true ] = GetConVar( "cl_gibbing_despawn_time" ):GetFloat(), 			[ false ] = GetConVar( "gibbing_despawn_time" ):GetFloat() 				},
		{ [ true ] = GetConVar( "cl_gibbing_gib_spawnrate" ):GetInt(), 				[ false ] = GetConVar( "gibbing_gib_spawnrate" ):GetInt() 				},
		{ [ true ] = GetConVar( "cl_gibbing_blood_stains_entities" ):GetBool(), 	[ false ] = GetConVar( "gibbing_blood_stains_entities" ):GetBool() 		},
		
		{ [ true ] = GetConVar( "cl_gibbing_max_side_velocity" ):GetInt(), 			[ false ] = GetConVar( "gibbing_max_side_velocity" ):GetInt() 			},
		{ [ true ] = GetConVar( "cl_gibbing_max_vertical_velocity" ):GetInt(),		[ false ] = GetConVar( "gibbing_max_vertical_velocity" ):GetInt() 		},
		{ [ true ] = GetConVar( "cl_gibbing_min_vertical_velocity" ):GetInt(),		[ false ] = GetConVar( "gibbing_min_vertical_velocity" ):GetInt()		},
		{ [ true ] = GetConVar( "cl_gibbing_velocity_scale_exponent" ):GetFloat(),	[ false ] = GetConVar( "gibbing_velocity_scale_exponent" ):GetFloat()	}
	
	}
	
	local max_gibs		= cvar_tbl[ 1 ][ cl_indie ]
	local despawn_time	= cvar_tbl[ 2 ][ cl_indie ]
	local amount 		= cvar_tbl[ 3 ][ cl_indie ]
	local stain_ents	= cvar_tbl[ 4 ][ cl_indie ]
	
	local side_vel		= cvar_tbl[ 5 ][ cl_indie ]
	local top_vel		= cvar_tbl[ 6 ][ cl_indie ]
	local bottom_vel	= cvar_tbl[ 7 ][ cl_indie ]
	local vel_exp		= cvar_tbl[ 8 ][ cl_indie ]
	
	local entity 	= data.Entity
	local type	 	= data.Type -- Normal or alien; but in the client!1!1!!
	local size		= data.Size
	local owner		= data.Owner
	local flags		= data.Flags
	
	local chance_mod 	= amount / 16
	local cubed_vol		= size ^ 0.33333
	local pos 			= nil
	local cl_gibs		= ent_table
	local new_gibs		= {}
	
	if ( owner:IsWorld() || !owner:IsValid() ) then pos = entity:WorldSpaceCenter() else pos = owner:WorldSpaceCenter() end
	
	if not ( owner:IsPlayer() || server_ragdoll ) then entity:Remove() else 
	
		net.Start( "RemovePlayerRagdoll" )
		net.WriteEntity( entity )
		net.SendToServer()
		
	end
	entity:EmitSound( "player/pl_fallpain3.wav", cubed_vol * 45, 100, 1 * size )
	
	if ( !t_resized ) then
	
		local mat 		= Material( "!viscera_mat" )
		local alien_mat = Material( "!alien_viscera" )
		local burnt_mat = Material( "!burnt_viscera" )

		local matx 		= Matrix()
		matx:Scale( Vector( 6, 6, 1 ) )

		mat:SetMatrix( "$basetexturetransform", matx )
		mat:SetMatrix( "$bumptransform", matx )
		alien_mat:SetMatrix( "$basetexturetransform", matx )
		burnt_mat:SetMatrix( "$basetexturetransform", matx )
		
		t_resized = true
		
	end
	
	local models = {
	
		[ 100 ] 			= { "models/props_junk/watermelon01_chunk02a.mdl", "models/props_junk/watermelon01_chunk02b.mdl" },
		[ 40 * chance_mod ] = "models/gibs/hgibs_rib.mdl", 
		[ 25 * chance_mod ] = "models/gibs/hgibs_spine.mdl",
		[ 20 * chance_mod ]	= "models/gibs/hgibs_scapula.mdl",
		[ 15 * chance_mod ]	= "models/gibs/hgibs.mdl",
		[ 0 ]				= "" -- Buffer entry.
		
	}

	local types = {
	
		[ models[ 100 ] ] 					= { 0, 999 },
		[ "models/gibs/hgibs.mdl" ] 		= { 0, 1   },
		[ "models/gibs/hgibs_rib.mdl" ]		= { 0, 6   },
		[ "models/gibs/hgibs_scapula.mdl" ] = { 0, 2   },
		[ "models/gibs/hgibs_spine.mdl" ]	= { 0, 3   }
		
	}
	
	if ( cubed_vol > 15 ) then
		-- Basically if the entity is large enough don't spawn any bones as they would be out of place.
		types[ "models/gibs/hgibs.mdl" ]		[ 1 ] = 999
		types[ "models/gibs/hgibs_rib.mdl" ]	[ 1 ] = 999
		types[ "models/gibs/hgibs_scapula.mdl" ][ 1 ] = 999
		types[ "models/gibs/hgibs_spine.mdl" ]	[ 1 ] = 999
		
	end
	
	if ( entity:LookupBone( "ValveBiped.Bip01_Head1" ) == nil ) then types[ "models/gibs/hgibs.mdl" ][ 1 ] = 999 end
	-- If the entity don't have a human head, don't make it spawn a human skull.
	for gib_index = 1, amount do
	
		local model 		= nil
		local fleshy 		= false
		local scale			= 1
		
		local chance 		= math.random( 1, 100 ) -- Primary chance variable, determines which model.
		local sub_chance	= math.random( 1, 2 ) -- Determines which shape the hunk of meat is gonna be.
		local chances 		= { 100, 40 * chance_mod, 25 * chance_mod, 20 * chance_mod, 15 * chance_mod, 0 }
		
		for type_index = 1, 5 do
		
			if ( types[ models[ chances[ type_index ] ] ][ 1 ] >= types[ models[ chances[ type_index ] ] ][ 2 ] ) then
			
				chances[ type_index ] = chances[ type_index - 1 ]
				
			end
			
		end
		-- Remember kids, if you don't want a lot of if statements, use a table and a loop.
		for ch_index = 1, 5 do
		
			local mdl_index 		= models[ chances[ ch_index ] ]
			local less_than_next	= chance > chances[ ch_index + 1 ]
			
			if ( chance <= chances[ ch_index ] && less_than_next ) then
			
				if ( mdl_index == models[ 100 ] ) then
				
					model 	= mdl_index[ sub_chance ]
					fleshy 	= true
					
				else
				
					model = mdl_index
					types[ model ][ 1 ] = types[ model ][ 1 ] + 1
					
				end

			break end
			
		end
		
		local gib = ents.CreateClientProp( model )
		local cl_model	= ClientsideModel( model )
		
		if ( fleshy ) then
		
			local a = cubed_vol / 4
			local b = amount / 16
			local c = a / b
			local d = c ^ ( cubed_vol / ( cubed_vol * 1.5 ) )
			
			if ( model == models[ 100 ][ 2 ] ) then scale = 1 * 1.25 * d
			else scale = 1 * 0.75 * d end
			
			if ( bit.band( flags, GIB_ONFIRE ) ~= GIB_ONFIRE ) then
			
				if ( type <= 0 ) then cl_model:SetMaterial( "!viscera_mat" )
				else
				
					cl_model:SetMaterial( "!alien_viscera" ) 
					cl_model:SetColor( Color( 223, 255, 0, 255 ) )
					
				end
				
			else
			
				cl_model:SetMaterial( "!burnt_viscera" )
				cl_model:SetColor( Color( 128, 128, 128, 255 ) )
				
			end
			
		elseif ( bit.band( flags, GIB_TERMINATOR ) == GIB_TERMINATOR && !fleshy ) then cl_model:SetMaterial( "phoenix_storms/gear" )
		elseif ( bit.band( flags, GIB_ONFIRE ) == GIB_ONFIRE && !bit.band( flags, GIB_TERMINATOR ) ~= GIB_TERMINATOR ) then
		
			cl_model:SetMaterial( "!burnt_viscera" )
			cl_model:SetColor( Color( 128, 128, 128, 255 ) )
			
		end

		gib:SetCollisionGroup( COLLISION_GROUP_WORLD )
		gib:SetNoDraw( true )
		gib:SetPos( pos )
		gib:SetAngles( AngleRand() )
		gib:SetModel( "models/props_junk/CinderBlock01a.mdl" )
		gib:Spawn()
		gib:Activate()
		gib:GetPhysicsObject():EnableMotion( false )
		
		cl_model:SetPos( gib:GetPos() )
		cl_model:SetAngles( gib:GetAngles() )
		cl_model:SetParent( gib )
		cl_model:SetModelScale( scale )
		cl_model:Spawn()
		
		gib:CallOnRemove( "RemovePartnerModel", function( entity )
		
			entity:GetNWEntity( "PartnerModel" ):Remove()
		
		end )
		
		gib:AddCallback( "PhysicsCollide", function( ent, data )
		
			if not ( ent:GetPos():Distance( ent:GetNWVector( "LastDecal" ) ) > 18 ) then return end

			local tr 		= ent:GetTouchTrace()
			local hit 		= data.HitPos
			local center 	= ent:WorldSpaceCenter()
			local line 		= hit -  ent:WorldSpaceCenter()

			local blood_colour = "Blood" 
			if ( ent:GetNWInt( "Blood" ) > 0 ) then blood_colour = "YellowBlood" end
			
			local blood = util.DecalMaterial( blood_colour )
			
			util.Decal( blood_colour, center, hit + line * 999, ent )
			
			ent:SetNWVector( "LastDecal", ent:GetPos() )
		
		end )
		
		gib:SetNWInt( "Blood", type )
		gib:SetNWFloat( "BirthDate", CurTime() )
		gib:SetNWBool( "Fleshy", fleshy )
		gib:SetNWBool( "Burnt",	bit.band( flags, GIB_ONFIRE ) == GIB_ONFIRE ) 
		gib:SetNWBool( "Dissolving", bit.band( flags, GIB_DISSOLVING ) == GIB_DISSOLVE )
		-- The variables below are internal and you in most cases you shouldn't touch them.
		gib:SetNWVector( "LastDecal", gib:GetPos() )
		gib:SetNWEntity( "OwnerOrigin", owner )
		gib:SetNWBool( "Spectated", false )
		gib:SetNWEntity( "PartnerModel", cl_model )
		gib:SetNWEntity( "PartnerSpecEnt", NULL )
		gib:SetNWFloat( "Scale", size )
		
		while ( #cl_gibs > max_gibs ) do
		
			local length 	= #cl_gibs
			local ent 		= cl_gibs[ #cl_gibs ]
		
			if ( !IsValid( ent ) ) then table.remove( cl_gibs, length ) else
			
				ent:Remove() 
				table.remove( cl_gibs, length )
				
			end
			
		end
	
		local phys 		= gib:GetPhysicsObject()
		local new_mass	= 14.31 * ( scale / 2 )
		
		phys:SetMass( new_mass )
		
		local vel_mult = new_mass ^ vel_exp / 10 -- Bigger gibs go farther, smaller gibs go less.
		
		local a = math.random( side_vel * -1, side_vel ) * vel_mult
		local b = math.random( side_vel * -1, side_vel ) * vel_mult
		local c = math.random( bottom_vel, top_vel ) * vel_mult
		
		gib:SetNWVector( "Velocity", Vector( a, b, c ) )
		gib:SetNWVector( "Torque", VectorRand( -100, 100 ) * vel_mult )
		
		table.insert( new_gibs, 1, gib )
		table.insert( cl_gibs, 1, gib )
		
	end
	
	local blood_decal 	= "Blood"
	local blood_colour 	= 0
	
	if ( type > 0 ) then
		
		blood_decal 	= "YellowBlood"
		blood_colour 	= 1
		
	end
	-- Very incredible 3x6 matrix.
	local sextants = {
	
		{  1,  0,  0 },
		{ -1,  0,  0 },
		{  0,  1,  0 },
		{  0, -1,  0 },
		{  0,  0,  1 },
		{  0,  0, -1 }
		
	}
	
	local filter = {}
	if ( stain_ents ) then 

		for fil_index, gib in ipairs( cl_gibs ) do table.insert( filter, 1, gib ) end
		
		table.insert( filter, 1, entity )
		table.insert( filter, 1, owner )
		
	else _, filter = ents.Iterator() end
	--[[
	This system allows blood decals/splats to be more disperesed across surfaces around the gibbed target
	by splitting it into six different directions, and those being: up, down, left, right, forwards, and backwards.
	
	You can imagine it as those depictions of a tesseract (4d cube), but instead the main shape is a sphere.
	The radius of the sphere defines the distance the traces can travel and the cubes inside define each sextant's
	primary direction or where the blood splat of the sextant will fall into.
	]]
	for prim_index, array in ipairs( sextants ) do -- Primary loop.
	
		local origin		= pos
		local effectdata 	= EffectData()
	
		effectdata:SetScale( 0.9 * cubed_vol )
		effectdata:SetFlags( 7 )
		effectdata:SetColor( blood_colour )
		effectdata:SetOrigin( origin )
		effectdata:SetNormal( Vector( array[ 1 ], array[ 2 ], array[ 3 ] ) )
	
		util.Effect( "bloodspray", effectdata )
	
		for sec_index = 1, 6 do -- Secondary loop, also as mentioned before defines how many blood splats per sextant.
			
			for ter_index, axis in ipairs( array ) do -- Tertiary  loop ( Hmm, yes fancy words ).
			
				if ( axis ~= 1 || axis ~= -1 ) then array[ ter_index ] = math.random( -100, 100 ) / 100 end
				
			end
			
			local vector	= Vector( table.concat( array, " " ) )
			local forward 	= pos + ( vector * 256 * cubed_vol / 10 )
			
			util.Decal( blood_decal, pos, forward, filter )
			
		end
		
	end

	hook.Run( "ClientPostEntityGibbed", new_gibs, data ) -- Run a hook that supplies the newly created gibs and the data used.
	
end