if surface then
	surface.CreateFont("DMB.BetaHUD.Armor", {
		font = "Trebuchet MS",
		size = 10,
		weight = 800,
		antialias = true
	})

	surface.CreateFont("DMB.BetaHUD.TimerLabel", {
		font = "Trebuchet MS",
		size = 12,
		weight = 900,
		antialias = true
	})

	surface.CreateFont("DMB.BetaHUD.TimerColon", {
		font = "Trebuchet MS",
		size = 22,
		weight = 900,
		antialias = true
	})

	local betasprites = {
		['0'] = surface.GetTextureID("vgui/hud/tfa_betahud/0"),
		['1'] = surface.GetTextureID("vgui/hud/tfa_betahud/1"),
		['2'] = surface.GetTextureID("vgui/hud/tfa_betahud/2"),
		['3'] = surface.GetTextureID("vgui/hud/tfa_betahud/3"),
		['4'] = surface.GetTextureID("vgui/hud/tfa_betahud/4"),
		['5'] = surface.GetTextureID("vgui/hud/tfa_betahud/5"),
		['6'] = surface.GetTextureID("vgui/hud/tfa_betahud/6"),
		['7'] = surface.GetTextureID("vgui/hud/tfa_betahud/7"),
		['8'] = surface.GetTextureID("vgui/hud/tfa_betahud/8"),
		['9'] = surface.GetTextureID("vgui/hud/tfa_betahud/9"),
		[' '] = surface.GetTextureID("vgui/hud/tfa_betahud/blank1"),
		['_'] = surface.GetTextureID("vgui/hud/tfa_betahud/blank2"),
		['hev'] = surface.GetTextureID("vgui/hud/tfa_betahud/hev"),
		['bar'] = surface.GetTextureID("vgui/hud/tfa_betahud/bar"),
		['health'] = surface.GetTextureID("vgui/hud/tfa_betahud/health"),
		['ammo'] = surface.GetTextureID("vgui/hud/tfa_betahud/ammo")
	}
	
	local tfalphamultipliers = {
		[' '] = 0.5,
		['_'] = 0.5,
		['bar'] = 0.5
	}
	
	local numberstrings = {
		['1'] = true,
		['2'] = true,
		['3'] = true,
		['4'] = true,
		['5'] = true,
		['6'] = true,
		['7'] = true,
		['8'] = true,
		['9'] = true,
		['0'] = true
	}
	
	local tfasecondaryonly = {
		['weapon_slam'] = true,
		['weapon_frag'] = true
	}
	
	local tfaclipsizes = {
		['weapon_smg1'] = 45,
		['weapon_ar2'] = 30,
		['weapon_slam'] = 3,
		['weapon_frag'] = 6,
		['weapon_rpg'] = 3	
	}
	
	local function tfadrawbeta( str, x, y, w, h, col )
		draw.NoTexture()
		local c2 = col and col or color_white
		local am = tfalphamultipliers[' ']
		am = am and am or 1
		surface.SetDrawColor(ColorAlpha(c2,c2.a*am))
		if numberstrings[str] then
			surface.SetTexture(betasprites[' '])
			surface.DrawTexturedRect(x,y,w,h)
		end
		local am = tfalphamultipliers[str]
		am = am and am or 1
		surface.SetDrawColor(ColorAlpha(c2,c2.a*am))
		surface.SetTexture(betasprites[str])
		surface.DrawTexturedRect(x,y,w,h)
	end

	local HiddenElements = {
		['CHudHealth']=true,
		['CHudBattery']=true,
		['CHudAmmo']=true,
		['CHudSecondaryAmmo']=true,
		['CHudDeathNotice']=true
	}

	local function TFAHideHud( el )
		if HiddenElements[el] then return false end
	end
	
	local borderw,borderh = 16,14
	local textw,texth = 24,24
	local textpaddingw,textpaddingh = -8,0
	local hudcol = Color(255,255,255,255)
	local hudcolaccent = Color( 255,255,255,255)
	local ammodigits=2
	local reservedigits=3
	
	local function drawBetaTimer(totalSeconds, centerX, y, col, colonGap)
		totalSeconds = math.Clamp(math.ceil(tonumber(totalSeconds) or 0), 0, 5999)

		local minutes = math.floor(totalSeconds / 60)
		local seconds = totalSeconds % 60
		local digits = string.format("%02d%02d", minutes, seconds)
		local digitWidth = 24
		local digitHeight = 24
		local digitStep = 16
		local groupWidth = digitWidth + digitStep
		local gap = tonumber(colonGap) or 12
		local totalWidth = groupWidth * 2 + gap
		local x = centerX - totalWidth * 0.5

		tfadrawbeta(string.sub(digits, 1, 1), x, y, digitWidth, digitHeight, col)
		tfadrawbeta(string.sub(digits, 2, 2), x + digitStep, y, digitWidth, digitHeight, col)
		draw.SimpleText(":", "DMB.BetaHUD.TimerColon", centerX, y - 2, col, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
		tfadrawbeta(string.sub(digits, 3, 3), x + groupWidth + gap, y, digitWidth, digitHeight, col)
		tfadrawbeta(string.sub(digits, 4, 4), x + groupWidth + gap + digitStep, y, digitWidth, digitHeight, col)
	end

	local function drawRoundTimer(ply, hudColor)
		local phase = GetGlobalString("DMB_RoundPhase", "")
		local endsAt = GetGlobalFloat("DMB_RoundEndsAt", 0)
		if phase == "" or endsAt <= 0 then return end

		local remaining = math.max(endsAt - CurTime(), 0)
		drawBetaTimer(remaining, ScrW() * 0.5, 10, hudColor, 4)

		if ply:Alive() then return end

		local respawnAt = ply:GetNWFloat("DMB_RespawnAt", 0)
		if respawnAt <= 0 then return end

		local respawnRemaining = math.max(respawnAt - CurTime(), 0)
		local centerY = ScrH() * 0.58
		draw.SimpleText("RESPAWN IN", "DMB.BetaHUD.TimerLabel", ScrW() * 0.5, centerY - 18, hudColor, TEXT_ALIGN_CENTER, TEXT_ALIGN_TOP)
		drawBetaTimer(respawnRemaining, ScrW() * 0.5, centerY, hudColor, 4)
	end

	local function getVitalsPlayer(ply)
		if ply:Alive() then return ply end

		local target = ply:GetNWEntity("DMB_SpectatorTarget")
		if IsValid(target) and target:IsPlayer() and target:Alive() then
			return target
		end

		return ply
	end

	local function TFAHudDraw()
		if GetConVarNumber("cl_drawhud",1)<1 then return end
	
		local i
		
		local ply = LocalPlayer()
		
		if !IsValid(ply) then return end

		if ply:Team() == TEAM_RESISTANCE then
			hudcol = Color(255, 210, 35, 255)
		elseif ply:Team() == TEAM_COMBINE then
			hudcol = Color(220, 45, 45, 255)
		else
			hudcol = Color(255, 255, 255, 255)
		end
		hudcolaccent = Color(math.max(hudcol.r - 85, 0), math.max(hudcol.g - 85, 0), math.max(hudcol.b - 85, 0), 255)
		
		local w,h = ScrW(),ScrH()

		drawRoundTimer(ply, hudcol)

		local vitalsPly = getVitalsPlayer(ply)
		local health = math.max(vitalsPly:Health(), 0)
		local armor = math.max(vitalsPly:Armor(), 0)
		
		local healthtextbl = {}
		
		local healthtextstr = tostring(health)
		
		i=1
			
		while i<=string.len(healthtextstr) do
			table.insert(healthtextbl,#healthtextbl+1,string.sub( healthtextstr, i,i))
			--armortextbl[i]=string.sub( armortextstr, i,i)
			i=i+1
		end
			
		while #healthtextbl<3 do
			table.insert(healthtextbl,1,"_")
		end
		
		i=1
		
		local xx = borderw
		
		local col = ( (health>20) and hudcol or hudcolaccent)
		
		tfadrawbeta( 'health', xx-2 ,ScrH()-borderh-texth-12,54,8,col)
		
		while i<=#healthtextbl do
			local txt = healthtextbl[i]
			if txt and betasprites[txt] then
				tfadrawbeta( txt , xx,ScrH()-borderh-texth,textw,texth,col )
			end
			xx=xx+textw+textpaddingw
			i=i+1
		end
		
		--if ply:Armor()>=1 then
		
			local armortextbl = {}
			
			local armortextstr = tostring(armor)
			
			i=1
			
			while i<=string.len(armortextstr) do
				table.insert(armortextbl,#armortextbl+1,string.sub( armortextstr, i,i))
				--armortextbl[i]=string.sub( armortextstr, i,i)
				i=i+1
			end
			
			while #armortextbl<3 do
				table.insert(armortextbl,1,"_")
			end
			
			i=1
			
			xx=xx+textw*2.4
			
			local col = ( (armor>20) and hudcol or hudcolaccent)
			
			draw.SimpleText("ARMOR", "DMB.BetaHUD.Armor", xx + 1, ScrH() - borderh - texth - 14, col, TEXT_ALIGN_LEFT, TEXT_ALIGN_TOP)
			
			while i<=#armortextbl do
				local txt = armortextbl[i]
				if txt and betasprites[txt] then
					tfadrawbeta( txt , xx,ScrH()-borderh-texth,textw,texth,col )
				end
				xx=xx+textw+textpaddingw
				i=i+1
			end
			
		--end
		
		local wep = ply:GetActiveWeapon()
		
		if IsValid(wep) then
		
			local doreserve,dosecondaryreserve = false, false, false
			
			local clipsize
			
			if wep.Primary and wep.Primary.ClipSize then
				clipsize = wep.Primary.ClipSize
			elseif tfaclipsizes[wep:GetClass()] then
				clipsize = tfaclipsizes[wep:GetClass()]
			else
				clipsize = 6
			end
		
			local ammo1=wep:Clip1()
			
			local ammo2 = wep:Clip2()
			
			local ammotype = wep:GetPrimaryAmmoType()
			local ammotypenum = tonumber(ammotype)
			
			if !ammotypenum then
				ammotypenum = 0
			end
			
			if wep.Primary and wep.Primary.Ammo then
				ammotype = wep.Primary.Ammo
			end
			
			local reserve1 = ply:GetAmmoCount( ammotype and ammotype or "" )
			
			local ammotype2 = wep:GetSecondaryAmmoType()
			local ammotype2num = tonumber(ammotype2)
			
			if !ammotype2num then
				ammotype2num = 0
			end
			
			if wep.Secondary and wep.Secondary.Ammo then
				ammotype2 = wep.Secondary.Ammo
			end
			
			local reserve2 = ply:GetAmmoCount( ammotype2 and ammotype2 or "" )
			
			if (ammo1<0 and reserve1>=0) then
				ammo1=reserve1
				doreserve = true
			elseif (ammo1<0 and reserve2>=0) or tfasecondaryonly[wep:GetClass()] then
				ammo1=reserve2
				dosecondaryreserve = true
			end
			
			local ammotexttbl = {}
			
			local ammotextstr = tostring(math.max(ammo1,0))
			
			i=1
			
			while i<=string.len(ammotextstr) do
				table.insert(ammotexttbl,#ammotexttbl+1,string.sub( ammotextstr, i,i))
				i=i+1
			end
			
			while (#ammotexttbl<ammodigits) do
				table.insert(ammotexttbl,1,"_")
				i=i+1
			end
			
			xx = ScrW()-102-8-(textpaddingw+textw)*#ammotexttbl
			
			col = hudcol
			
			if ammotype and ammotype!="none" and ammotypenum>=0 then
				
				tfadrawbeta( "bar" , ScrW()-105,ScrH()-borderh-texth,8,texth,col )
				
				col = ( (ammo1>clipsize/3) and hudcol or hudcolaccent)
			
				tfadrawbeta( "ammo" , xx+3,ScrH()-borderh-texth-12,32,8,col )
				
				i=1
				
				while i<=#ammotexttbl do
					local txt = ammotexttbl[i]
					if txt and betasprites[txt] then
						tfadrawbeta( txt , xx,ScrH()-borderh-texth,textw,texth,col )
					end
					xx=xx+textw+textpaddingw
					i=i+1
				end
				
			end
			
			if !(doreserve or dosecondaryreserve) then
			
				local ammotexttbl2 = {}
				
				local ammotextstr2 = tostring(math.max(reserve1,0))
				
				i=1
				
				while i<=string.len(ammotextstr2) do
					table.insert(ammotexttbl2,#ammotexttbl2+1,string.sub( ammotextstr2, i,i))
					i=i+1
				end
				
				while (#ammotexttbl2<reservedigits) do
					table.insert(ammotexttbl2,1,"_")
					i=i+1
				end
				
				xx = ScrW()-94
				
				col = hudcol
				
				i=1
				
				while i<=#ammotexttbl2 do
					local txt = ammotexttbl2[i]
					if txt and betasprites[txt] then
						tfadrawbeta( txt , xx,ScrH()-borderh-texth*(3/4),textw/2,texth/2,col )
					end
					xx=xx+textw/2+textpaddingw/2
					i=i+1
				end
				
				if ammotype2 and ammotype2!="none" and ammotype2num>=0 then
				
					local ammotexttbl3 = {}
					
					local ammotextstr3 = tostring(math.max(reserve2,0))
					
					i=1
					
					while i<=string.len(ammotextstr3) do
						table.insert(ammotexttbl3,#ammotexttbl3+1,string.sub( ammotextstr3, i,i))
						i=i+1
					end
					
					while (#ammotexttbl3<ammodigits) do
						table.insert(ammotexttbl3,1,"_")
						i=i+1
					end
					
					xx = ScrW()-28-(textpaddingw+textw*(3/4))*#ammotexttbl3
					
					col = ( (reserve2>2) and hudcol or hudcolaccent)
					
					i=1
					
					while i<=#ammotexttbl3 do
						local txt = ammotexttbl3[i]
						if txt and betasprites[txt] then
							tfadrawbeta( txt , xx,ScrH()-borderh-texth*(3/4),textw/2,texth/2,col )
						end
						xx=xx+textw/2+textpaddingw/2
						i=i+1
					end
					
				end
				
			end
			
		end
	end
	
	hook.Add( 'HUDShouldDraw', 'DMB_BetaHUD_HideDefault', TFAHideHud )

	hook.Add( 'HUDPaint', 'DMB_BetaHUD_Draw', TFAHudDraw )
end

hook.Add("HUDShouldDraw", "DMB_KeepDefaultCrosshair", function(name)
    if name == "CHudCrosshair" then
        return true
    end
end)
