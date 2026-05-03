if SERVER then
    vetes_words_max_characters = CreateConVar("vetes_words_max_characters", 50, FCVAR_ARCHIVE, "The maximum amount of characters. If the message exceeds the entity will not be spawned.")
    vetes_words_filtered_messages_regex = CreateConVar("vetes_words_filtered_messages_regex", "^[/@!]", FCVAR_ARCHIVE, "If the text matches this regex, then the entity will not be spawned.")
    AddCSLuaFile()
elseif CLIENT then
    SWEP.WepSelectIcon = surface.GetTextureID("weapons/vetes/weapon_words_hurt.vtf")
    SWEP.IconOverride = "weapons/vetes/weapon_words_hurt.vtf"
    killicon.Add("vetes_words", "weapons/vetes/killicon_words_hurt", Color(255, 255, 255, 255))
end

SWEP.PrintName = "Words Hurt"
SWEP.Author = "Vetes"
SWEP.Purpose = "Words can hurt, too :("
SWEP.Instructions = "While this weapon is out, if you send a text message in game you will throw your typed words at the direction/person you're facing."
SWEP.Weight = 5
SWEP.Slot = 4
SWEP.SlotPos = 10
SWEP.AutoSwitchTo = false
SWEP.AutoSwitchFrom = false
SWEP.DrawAmmo = false
SWEP.DrawCrosshair = true
SWEP.ViewModel = Model("models/weapons/v_hands.mdl")
SWEP.WorldModel = Model("models/vetes/words_hurt_wmodel.mdl")
SWEP.Category = "Vetes' SWeps"
SWEP.Spawnable = true
SWEP.AdminSpawnable = true
SWEP.HoldType = "normal"

SWEP.Primary.ClipSize = -1
SWEP.Primary.DefaultClip = -1
SWEP.Primary.Automatic = false
SWEP.Primary.Ammo = "none"
SWEP.Primary.Sound = Sound("weapons/pistol/pistol_fire2.wav")
SWEP.Primary.Delay = 1
SWEP.Primary.SoundLevel = 90
SWEP.Primary.PitchPercent = 100
SWEP.Primary.Volume = 0.75

SWEP.Secondary.ClipSize = -1
SWEP.Secondary.DefaultClip = -1
SWEP.Secondary.Automatic = false
SWEP.Secondary.Ammo = "none"

function SWEP:Initialize()
    self:SetHoldType(self.HoldType)
    self.TimeUntilNextMessage = CurTime()
    self:DrawShadow(false)
end

function SWEP:PrimaryAttack() end

function SWEP:SecondaryAttack() end

if SERVER then
    hook.Add("PlayerSay", "vetes_words_hurt", function( ply, text )
        local activeWeapon = ply:GetActiveWeapon()
        if not IsValid(activeWeapon) or activeWeapon:GetClass() ~= "weapon_vetes_words_hurt"
            or #text > vetes_words_max_characters:GetInt()
            or text:match(vetes_words_filtered_messages_regex:GetString()) then return end
        if activeWeapon.TimeUntilNextMessage - CurTime() >= activeWeapon.Primary.Delay then return end
        activeWeapon.TimeUntilNextMessage = CurTime() + activeWeapon.Primary.Delay
        local words = ents.Create("vetes_words")
        if not IsValid(words) then return end
        words:SetOwner(ply)
        local ownerEyeAngles = ply:EyeAngles()
        words:SetAngles(ownerEyeAngles + Angle(90, 0, 0))
        words:SetPos(ply:EyePos() - Vector(0, 0, 20) + ownerEyeAngles:Forward() * 10 + Vector(0, 0, 20))
        words:SetNW2String("vetes_words_text", text)
        words:Spawn()
        ply:EmitSound(activeWeapon.Primary.Sound, activeWeapon.Primary.SoundLevel, activeWeapon.Primary.PitchPercent, activeWeapon.Primary.Volume)
    end)
end

function SWEP:DrawWorldModel()
    if not IsValid(self:GetOwner()) then
        self:DrawModel()
    end
end

function SWEP:DrawWorldModelTranslucent()
    if not IsValid(self:GetOwner()) then
        self:DrawModel()
    end
end