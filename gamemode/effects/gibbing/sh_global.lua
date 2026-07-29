if ( CLIENT ) then

	CreateMaterial( "viscera_mat", "VertexLitGeneric", {
		[ "$basetexture" ]	= "models/flesh",
		[ "$bumpmap" ]		= "models/flesh_nrm",
		[ "$model" ]		= 1
	} )
	CreateMaterial( "alien_viscera", "VertexLitGeneric", {
		[ "$basetexture" ]	= "models/antlion/antlion_innards",
		[ "$model" ]		= 1
	} )
	CreateMaterial( "burnt_viscera", "VertexLitGeneric", {
		[ "$basetexture" ]	= "models/props_foliage/tree_deciduous_01a_trunk",
		[ "$model" ]		= 1
	} )
	
end

GIB_TERMINATOR	= 1
GIB_ONFIRE		= 2
GIB_DISSOLVING	= 4

if ( !SERVER ) then return end

util.AddNetworkString( "SendDMGInfo" )
util.AddNetworkString( "RemovePlayerRagdoll" )
util.AddNetworkString( "UpdateServerGibsList" )
util.AddNetworkString( "CreateClientGibSpray" )
util.AddNetworkString( "RemoveClientPlayerGibs" )
util.AddNetworkString( "ClientSpectateStuff" )
util.AddNetworkString( "InitClientSpec" )
util.AddNetworkString( "RemoveSpecEnt" )
util.AddNetworkString( "ClearClientGibs" )

hook.Add( "Initialize", "ServerStart", function()

	util.PrecacheModel( "models/gibs/hgibs_rib.mdl" )
	util.PrecacheModel( "models/gibs/hgibs_spine.mdl" )
	util.PrecacheModel( "models/gibs/hgibs.mdl" )
	util.PrecacheModel( "models/gibs/hgibs_scapula.mdl" )
	util.PrecacheModel( "models/props_junk/watermelon01_chunk02a.mdl" )
	util.PrecacheModel( "models/props_junk/watermelon01_chunk02b.mdl" )

end )