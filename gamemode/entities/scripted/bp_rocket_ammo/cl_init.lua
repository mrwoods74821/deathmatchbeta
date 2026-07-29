
function ENT:Initialize()
	if self:GetModel() ~= self.Model then
		self:SetModel(self.Model)
	end
end

function ENT:Draw()
	if self:GetModel() ~= self.Model then
		self:SetModel(self.Model)
	end

	self:DrawModel()
end

function ENT:Think()
end
