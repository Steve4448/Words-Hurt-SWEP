if SERVER then
    AddCSLuaFile()
end
ENT.Base = "base_gmodentity"
ENT.Type = "anim"
ENT.PrintName = "Words"
ENT.Spawnable = false
ENT.Model = Model("models/hunter/plates/plate025x150.mdl")
ENT.AdminSpawnable = false
ENT.PhysgunDisabled = true
ENT.DoNotDuplicate = true
ENT.DisableDuplicator = true
ENT.Lifespan = 6
ENT.VelocityMagnitude = 1000
ENT.CollisionDamage = 25
ENT.DamageCooldownTime = 1
ENT.FontType = "Trebuchet24"
ENT.TextModels = {
    ["small"] = "models/hunter/plates/plate025x075.mdl",
    ["medium"] = "models/hunter/plates/plate025x125.mdl",
    ["large"] = "models/hunter/plates/plate025x175.mdl",
    ["x-large"] = "models/hunter/plates/plate025x3.mdl"
}

ENT.AvailableTextColors = {
    ["white"]  = color_white,
    ["purple"] = Color(128, 0, 128),
    ["red"]    = Color(255, 0, 0),
    ["cyan"]   = Color(0, 255, 255),
    ["orange"] = Color(255, 165, 0),
    ["brown"]  = Color(139, 69, 19),
    ["pink"]   = Color(255, 192, 203),
    ["yellow"] = Color(255, 255, 0),
    ["grey"]   = Color(128, 128, 128),
    ["black"]  = color_black,
    ["blue"]   = Color(0, 0, 255)
}


function ENT:Initialize()
    local texttd = self:GetNW2String("vetes_words_text", "")
    self.SpawnTime = CurTime()

    if CLIENT then
        self.TotalTextWidth = 0
        self.TotalTextHeight = 0
        self.TextToDraw = {}
        surface.SetFont(self.FontType)
        local lastPos = 1

        for clr, txt, endPos in string.gmatch(texttd, "{(.-) (.-)}()") do -- color support for https://www.gmodstore.com/market/view/scb
            local startPos = texttd:find("{" .. clr .. " " .. txt .. "}", lastPos, true)
            if startPos and startPos > lastPos then
                local preText = texttd:sub(lastPos, startPos - 1)
                local preTextWidth, preTextHeight = surface.GetTextSize(preText)
                table.insert(self.TextToDraw, {text = preText, color = self.AvailableTextColors["white"], width = preTextWidth, height = preTextHeight, flashes = false})
                self.TotalTextWidth = self.TotalTextWidth + preTextWidth
                self.TotalTextHeight = preTextHeight
            end

            local textWidth, textHeight = surface.GetTextSize(txt)
            clr = clr:lower()
            if self.AvailableTextColors[clr] then
                clr = self.AvailableTextColors[clr]
            elseif clr == "*" then
                clr = "rainbow"
            elseif clr:match("^#?%x%x%x%x%x%x$") then
                if #clr == 7 then clr = clr:sub(2) end -- Remove '#' if present
                clr = Color(tonumber(clr:sub(1, 2), 16), tonumber(clr:sub(3, 4), 16), tonumber(clr:sub(5, 6), 16))
            else
                clr = self.AvailableTextColors["white"]
            end

            table.insert(self.TextToDraw, {text = txt, color = clr, width = textWidth, height = textHeight, flashes = false})
            self.TotalTextWidth = self.TotalTextWidth + textWidth
            self.TotalTextHeight = textHeight
            lastPos = endPos
        end

        -- Add any remaining text after the last match
        if lastPos <= #texttd then
            local remainingText = texttd:sub(lastPos)
            local remainingTextWidth, remainingTextHeight = surface.GetTextSize(remainingText)
            table.insert(self.TextToDraw, {text = remainingText, color = self.AvailableTextColors["white"], width = remainingTextWidth, height = remainingTextHeight, flashes = false})
            self.TotalTextWidth = remainingTextWidth
            self.TotalTextHeight = remainingTextHeight
        end

        self.TextToDrawCount = table.Count(self.TextToDraw)
        return -- only server after this point
    end
    self.DamageCooldown = 0
    local textSize = #texttd
    if textSize <= 16 then
        self:SetModel(self.TextModels["small"])
    elseif textSize > 16 and textSize < 30 then
        self:SetModel(self.TextModels["medium"])
    elseif textSize >= 30 and textSize < 50 then
        self:SetModel(self.TextModels["large"])
    elseif textSize >= 50 then
        self:SetModel(self.TextModels["x-large"])
    end
    self:SetMoveType(MOVETYPE_FLY)
    self:SetSolid(SOLID_BBOX)
    self:PhysicsInit(SOLID_VPHYSICS)
    self:DrawShadow(false)
    local phys = self:GetPhysicsObject()
    if not IsValid(phys) then self:Remove() return false end
    --phys:SetMaterial("gmod_bouncy")
    phys:EnableGravity(false)
    phys:SetMass(25)
    phys:SetVelocity((self:GetAngles() - Angle(90, 0, 0)):Forward() * self.VelocityMagnitude)
    phys:Wake()
    --phys:EnableMotion(false)
end

function ENT:PhysicsCollide(data, phys)
    if CLIENT or CurTime() - self.DamageCooldown < self.DamageCooldownTime then return end
    local hitEntity = data.HitEntity
    if not IsValid(hitEntity) or data.Speed < 100 then return end -- Ignore weak collisions as well
    if hitEntity:IsPlayer() or hitEntity:IsNPC() then
        local dmgInfo = DamageInfo()
        dmgInfo:SetDamage(self.CollisionDamage)
        dmgInfo:SetMaxDamage(self.CollisionDamage)
        dmgInfo:SetDamageType(DMG_BULLET)
        dmgInfo:SetAttacker(self:GetOwner())
        dmgInfo:SetInflictor(self)
        dmgInfo:SetDamageForce(data.OurOldVelocity * 0.1)
        hitEntity:TakeDamageInfo(dmgInfo)
        self.DamageCooldown = CurTime()
    end
end

function ENT:Think()
    if CLIENT then
        return false
    end
    if CurTime() - self.SpawnTime >= self.Lifespan then
        self:Remove()
    end
    return false
end

if CLIENT then
    function ENT:Draw()
        if self.TextToDrawCount == 0 then
            return
        end

        local function DrawText(pos, ang, offsetX, background)
            local textWidth = 0
            local boxPadding = 20
            if background then
                cam.Start3D2D(pos, ang, 0.3)
                    draw.RoundedBox(0, -self.TotalTextWidth / 2 - boxPadding / 2, -22, self.TotalTextWidth + boxPadding, self.TotalTextHeight + boxPadding, Color(0, 0, 0, 200))
                cam.End3D2D()
            end
            cam.Start3D2D(pos + ang:Up() * 0.1, ang, 0.3)
                for _, v in ipairs(self.TextToDraw) do
                    local textColor = nil
                    if v.color == "rainbow" then
                        local hue = (CurTime() * 100) % 360 -- Cycle through colors over time
                        textColor = HSVToColor(hue, 1, 1)
                    end
                    draw.SimpleText(v.text, self.FontType, textWidth + offsetX, 0, textColor or v.color, TEXT_ALIGN_LEFT, TEXT_ALIGN_CENTER)
                    textWidth = textWidth + v.width
                end
            cam.End3D2D()
            return textWidth
        end

        -- Draw front-facing text
        local angFront = self:GetAngles()
        angFront:RotateAroundAxis(angFront:Up(), 270)
        angFront:RotateAroundAxis(angFront:Forward(), 180)
        local width = DrawText(self:GetPos(), angFront, -self.TotalTextWidth / 2, true)

        -- Draw back-facing text (mirrored)
        local angBack = self:GetAngles()
        angBack:RotateAroundAxis(angBack:Up(), 90)
        DrawText(self:GetPos(), angBack, -width + self.TotalTextWidth / 2)
    end
end

function ENT:GetTextColor()
    return self.TextColor
end