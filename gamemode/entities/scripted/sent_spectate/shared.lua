--[[ 
	This entity exists as a way to avoid having the player's camera zoomed way out due to the gibs being scaled.
	So the solution is to make a new entity that is not rendered at all and is removed when it is not parented.
	The entity also has no physics or any movetype so it pretty much can't interact with the world saving on peformance.
]]--
ENT.Type		= "anim"
ENT.Base		= "base_gmodentity"

ENT.Client		= false
ENT.AssignedPos	= nil

function ENT:Initialize()

	self:SetModel( "models/hunter/blocks/cube025x025x025.mdl" )
	self:SetNoDraw( true )
	
	self:SetMoveType( MOVETYPE_NONE )
	self:SetSolid( SOLID_NONE )
	
	self:PhysWake()

end

function ENT:Think()

	if ( !SERVER ) then return end

	if ( !IsValid( self:GetParent() ) && !self.Client ) then self:Remove() 
	elseif ( self.Client ) then
	
		if ( self.AssignedPos == nil ) then self:Remove() end
		self:SetPos( self.AssignedPos ) 
		self:NextThink( CurTime() )
		
		return true
	
	end

end