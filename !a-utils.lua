if not _G.charSelectExists then return end

E_MODEL_STARBIT_COIN        = smlua_model_util_get_id("jers_rosa_starbit_coin_geo")
E_MODEL_STARBIT_PROJECTILE  = smlua_model_util_get_id("jers_rosa_starbit_projectile_geo")
E_MODEL_SLINGSTAR           = smlua_model_util_get_id("jers_rosa_sling_star_geo")
E_MODEL_SLINGSTAR_PIECE     = smlua_model_util_get_id("jers_rosa_sling_star_piece_geo")

SOUND_ROSA_GALAXY_SPIN      = audio_sample_load("rosa_galaxy_spin.ogg")
SOUND_ROSA_STARBIT_COLLECT  = audio_sample_load("sound_rosa_starbit_collect.ogg")
SOUND_ROSA_STARBIT_HIT      = audio_sample_load("sound_rosa_starbit_hit.ogg")
SOUND_ROSA_STARBIT_MISS     = audio_sample_load("sound_rosa_starbit_miss.ogg")
SOUND_ROSA_STARBIT_SHOOT    = audio_sample_load("sound_rosa_starbit_shoot.ogg")
SOUND_ROSA_SLINGSTAR_APPEAR = audio_sample_load("sound_rosa_slingstar_appear.ogg")
SOUND_ROSA_SLINGSTAR_CHARGE = audio_sample_load("sound_rosa_slingstar_prepare.ogg")
SOUND_ROSA_SLINGSTAR_LAUNCH = audio_sample_load("sound_rosa_slingstar_launch.ogg")
SOUND_ROSA_SLINGSTAR_FINISH = audio_sample_load("sound_rosa_slingstar_finish.ogg")

TEX_ROSA_TARGET_POITNER     = get_texture_info("rosa_hud_pointer")
TEX_ROSA_STARBIT            = get_texture_info("rosa_hud_starbit")
TEX_ROSA_STAR_PIECES        = get_texture_info("rosa_hud_slingstar")
TEX_ROSA_SHOP_SLINGSTAR     = get_texture_info("rosa_hud_shop_slingstar")

rosaStarbitRange = 2000
rosaGrabRange = 500
rosaSlingStarCooldown = 45
rosaSlingHudTimerMax = 120
id_bhvCoinsRedCoin = get_id_from_behavior_name("bhvCoinsRedCoin")

ARG_GALAXY_SPIN_AIR = 0
ARG_GALAXY_SPIN_FAST = 1
ARG_GALAXY_SPIN_GROUND = 2
ARG_SLINGSTAR_LAUNCH = 3
ARG_CREATE_SLINGSTAR_UP = 4
ARG_CREATE_SLINGSTAR_FRONT = 5

rosaAttackTypes = {
    [id_bhvEnemyLakitu]     = true,
    [id_bhvFlyGuy]          = true,
    [id_bhvSnufit]          = true,
    [id_bhvSwoop]           = true,
    [id_bhvSpindrift]       = true,
    [id_bhvFlyingBookend]   = true,
}

rosaGrabTypes = {
    [id_bhvBreakableBoxSmall]   = true,
    [id_bhvBobomb]              = true,
    [id_bhvJumpingBox]          = true,
    [id_bhvSmallPenguin]         = true,
}

function pause_check()
    local m = gMarioStates[0]

    if (_G.charSelectExists and _G.charSelect.is_menu_open()) or is_game_paused() then
        return 0
    elseif m.action == ACT_START_SLEEPING or m.action == ACT_SLEEPING or (m.actionTimer < 80 and (m.action == ACT_STAR_DANCE_EXIT or m.action == ACT_STAR_DANCE_NO_EXIT or m.action == ACT_STAR_DANCE_WATER)) then
        return 0.2
    else
        return 1
    end
end

function rosa_dress_physbone(rotNode)
    local o = geo_get_current_object()
    local m = geo_get_mario_state()
    local isMario = m.marioObj == o
    --local ang = degrees_to_sm64(50)
    local spinTime = m.pos.y == m.floorHeight and 20 or 26

    if isMario then
        if m.action == ACT_SIDE_FLIP then
            if m.actionArg ~= 73 then -- fucked up compat of evilswag
                rotNode.rotation.x = math.clamp(m.vel.y, 0, 100) * 0x80
                rotNode.rotation.z = math.clamp(m.vel.y, -100, 0) * -0x80
            end
        end
        if m.action == ACT_DIVE then
            rotNode.rotation.x = 0
            rotNode.rotation.z = m.vel.y * -0x40
        end
        if (m.action == ACT_ROSA_ATTACK or m.action == ACT_ROSA_ACTION) then
            if m.actionArg <= ARG_GALAXY_SPIN_GROUND then
                rotNode.rotation.y = degrees_to_sm64((spinTime - (math.clamp(m.actionTimer, 0, spinTime))) * 4)
            elseif m.actionArg == ARG_SLINGSTAR_LAUNCH then
                rotNode.rotation.y = 0
            end
        elseif m.action == ACT_IDLE then
            rotNode.rotation.x = math.sin((m.marioObj.header.gfx.animInfo.animFrame)*0.21) * degrees_to_sm64(5)
            rotNode.rotation.y = math.sin((m.marioObj.header.gfx.animInfo.animFrame + 15)*0.21) * degrees_to_sm64(20)
        else
            rotNode.rotation.y = 0
        end
        if m.action == ACT_BUTT_SLIDE or m.action == ACT_HOLD_BUTT_SLIDE then
            rotNode.rotation.z = -0x1000
        end
        if m.action & ACT_FLAG_RIDING_SHELL ~= 0 then
            rotNode.rotation.x = -0x80
            rotNode.rotation.z = -0x1000
        end
        if smlua_anim_util_get_current_animation_name(m.marioObj) == "jers_rosa_galaxy_spin_fly" then
            rotNode.rotation.x = 0
            rotNode.rotation.y = 0
            rotNode.rotation.z = 0
        end
    end
end

if _G.betterCoins then
    _G.betterCoins.add_shop_item({
        name = "Sling Star Piece",
        key = "rosaSlingStar",
        texture = TEX_ROSA_SHOP_SLINGSTAR,
        description = "Some shiny things crashed into my \nbackyard last night and broke into \n5 chunks each! I tried putting \nthem back together with scotch \ntape but it didn't go so well... \n\nI'll only sell these to someone who \nknows a lot about them. \n\nPurchase for 1 Sling Star piece",
        coins = 10,
        before_interact = function(item)
            local m = gMarioStates[0]
            local e = gRosaStates[m.playerIndex]
            if e.slingStarPieces == 5 or charSelect.character_get_current_number() ~= CT_ROSA then
                return false
            else
                return true
            end
        end,
        interact = function(item)
            local m = gMarioStates[0]
            local e = gRosaStates[m.playerIndex]
            e.slingStarPieces = e.slingStarPieces + 1
            if e.slingStarPieces == 5 then
                e.hudSlingRot = 0x10000 / 0.8
                audio_sample_play(SOUND_ROSA_SLINGSTAR_FINISH, m.pos, pause_check())
            end
            return true
        end,
        type = "Meter",
    })
end