if not _G.charSelectExists then return end

ACT_ROSA_ACTION = allocate_mario_action(ACT_GROUP_AIRBORNE | ACT_FLAG_AIR | ACT_FLAG_ALLOW_VERTICAL_WIND_ACTION)
ACT_ROSA_ATTACK = allocate_mario_action(ACT_GROUP_AIRBORNE | ACT_FLAG_AIR | ACT_FLAG_ALLOW_VERTICAL_WIND_ACTION)

gRosaStates = {}
for i = 0, MAX_PLAYERS - 1 do
    gRosaStates[i] = {
        targetObj = nil,
        isShooting = false,
        starbits = 0,
        grabbedObj = {
            active = false,
            obj = nil,
            angle = 0,
            dist = 0,
        },
        slingStarPieces = 0,
        slingSpeed = 0,
        hudSlingOffset = 0,
        hudSlingTimer = 0,
        hudSlingRot = 0,
    }
end

---@param m MarioState
local function do_rosa_twirl_particles(m)
    local offset = 100
    local posR = gVec3fZero{}
    local posL = gVec3fZero{}
    local angR = m.faceAngle.y + 0x4000
    posR.x = m.pos.x + math.sin(m.actionTimer*0.6) * offset
    posR.z = m.pos.z + math.cos(m.actionTimer*0.6) * offset
    posR.y = m.pos.y + 90
    spawn_non_sync_object(id_bhvShrinkParticle, E_MODEL_SPARKLES_ANIMATION, posR.x, posR.y, posR.z, function(o)
        o.oBehParams = 2
    end)
end

---@param m MarioState
---@returns Object
local function rosa_find_target(m)
    for key in pairs(rosaAttackTypes) do
        local nearestObj = cur_obj_nearest_object_with_behavior(get_behavior_from_id(key))
        if nearestObj and dist_between_objects(m.marioObj, nearestObj) < rosaStarbitRange then
            return nearestObj
        end
    end
    --djui_chat_message_create("no targets found")
end

---@param m MarioState
local function rosa_shoot_starbit(m)
    local e = gRosaStates[m.playerIndex]
    if not e.targetObj then return end
    m.faceAngle.y = mario_obj_angle_to_object(m, e.targetObj)
    e.starbits = e.starbits - 1
    e.isShooting = true
    if m.playerIndex == 0 then
        spawn_sync_object(id_bhvStarbitProjectile, E_MODEL_NONE, m.pos.x, m.pos.y + 120, m.pos.z, function(o)
            o.parentObj = e.targetObj
        end)
    end
end

---@param m MarioState
---@param o Object grabbedObj
local function rosa_gravity_grab_init(m, o)
    local e = gRosaStates[m.playerIndex]
    e.grabbedObj.active = true
    e.grabbedObj.obj = o
    e.grabbedObj.dist = dist_between_object_and_point(o, m.pos.x, o.oPosY, m.pos.z)
    e.grabbedObj.angle = mario_obj_angle_to_object(m, o)
end
local function rosa_gravity_grab_loop(m, o)
    local e = gRosaStates[m.playerIndex]
    if not o or o.activeFlags == ACTIVE_FLAG_DEACTIVATED then
        e.grabbedObj.active = false
        e.grabbedObj.obj = nil
        o.oIntangibleTimer = 0
    end

    local grabbedObjDist3D = dist_between_objects(m.marioObj, e.grabbedObj.obj)

    if m.action & ACT_FLAG_INTANGIBLE == 0 and e.grabbedObj.dist > 0 then
        e.grabbedObj.dist = e.grabbedObj.dist - 15
    end
    e.grabbedObj.angle = e.grabbedObj.angle + ((grabbedObjDist3D + 1000) * 2)

    o.oPosY = approach_s16_asymptotic(o.oPosY, m.pos.y + 100, 5)
    o.oPosX = m.pos.x + sins(e.grabbedObj.angle) * e.grabbedObj.dist
    o.oPosZ = m.pos.z + coss(e.grabbedObj.angle) * e.grabbedObj.dist
    obj_set_vel(o, 0, 0, 0)
    o.oForwardVel = 0
    o.oMoveAngleYaw = e.grabbedObj.angle
    o.oFaceAngleYaw = e.grabbedObj.angle

    if m.playerIndex == 0 and (
    e.grabbedObj.dist < 70 and
    e.grabbedObj.obj.oPosY < m.pos.y + 200 and
    e.grabbedObj.obj.oPosY > m.pos.y - 50
    ) then
        o.oIntangibleTimer = 0

        if m.action & (ACT_FLAG_INVULNERABLE | ACT_FLAG_INTANGIBLE) ~= 0 or m.action & ACT_GROUP_MASK >= ACT_GROUP_SUBMERGED then
            m.usedObj = nil
        else
            m.interactObj = o
            m.usedObj = o
            if o.oSyncID ~= 0 then network_send_object(o, true) end
            if m.action & ACT_FLAG_AIR == 0 then
                set_mario_action(m, ACT_HOLD_IDLE, 0)
            else
                set_mario_action(m, ACT_HOLD_FREEFALL, 0)
            end
            mario_grab_used_object(m)
        end
        e.grabbedObj.active = false
    else
        o.oIntangibleTimer = -1
        spawn_non_sync_object(id_bhvShrinkParticle, E_MODEL_SPARKLES_ANIMATION, o.oPosX, o.oPosY, o.oPosZ, function(trail)
            trail.oBehParams = 2
        end)
    end
end
-----------
-- MOVES --
-----------

---@param m MarioState
local function act_galaxy_spin_air(m)
    local e = gRosaStates[m.playerIndex]
    local speedCap = 40
    smlua_anim_util_set_animation(m.marioObj, "jers_rosa_galaxy_spin_air")
    m.marioBodyState.handState = e.isShooting and MARIO_HAND_PEACE_SIGN or MARIO_HAND_OPEN

    if m.actionTimer == 0 then
        audio_sample_play(SOUND_ROSA_GALAXY_SPIN, m.pos, 1)
        set_anim_to_frame(m, 0)
        m.vel.y = 30
        if e.targetObj then
            rosa_shoot_starbit(m)
        end
        if m.forwardVel > speedCap and m.actionArg ~= ARG_GALAXY_SPIN_FAST then
            m.forwardVel = math.clamp(m.forwardVel * 0.5, speedCap, 9999999)
        end
    end
    local stepResult = common_air_action_step(m, ACT_FREEFALL_LAND, MARIO_ANIM_RUNNING_UNUSED, AIR_STEP_CHECK_LEDGE_GRAB)
    m.vel.y = m.vel.y + 1

    if m.actionTimer < 15 and stepResult == AIR_STEP_NONE then
        do_rosa_twirl_particles(m)
    elseif m.action == ACT_ROSA_ATTACK then
        m.action = ACT_ROSA_ACTION
    end

    if m.action == ACT_ROSA_ACTION and e.targetObj and m.input & INPUT_B_PRESSED ~= 0 then
        m.action = ACT_ROSA_ATTACK
        m.actionTimer = -1
    end

    if (m.input & INPUT_Z_PRESSED) ~= 0 then
        set_mario_action(m, ACT_GROUND_POUND, 0)
    end
end

---@param m MarioState
local function act_galaxy_spin_ground(m)
    local e = gRosaStates[m.playerIndex]
    local speed = m.forwardVel
    set_mario_animation(m, MARIO_ANIM_RUNNING_UNUSED)
    smlua_anim_util_set_animation(m.marioObj, "jers_rosa_galaxy_spin_ground")
    m.marioBodyState.handState = (e.isShooting and MARIO_HAND_PEACE_SIGN) or (m.actionTimer < 15 and MARIO_HAND_OPEN) or MARIO_HAND_FISTS

    if m.actionTimer == 0 then
        audio_sample_play(SOUND_ROSA_GALAXY_SPIN, m.pos, 1)
        set_anim_to_frame(m, 0)
        m.vel.y = 0
        if e.targetObj then
            rosa_shoot_starbit(m)
        end
    end
    local stepResult = perform_ground_step(m)
    if stepResult == GROUND_STEP_LEFT_GROUND then
        set_mario_action(m, ACT_FREEFALL, 0)
    elseif stepResult == GROUND_STEP_HIT_WALL then
        mario_bonk_reflection(m, 0)
        m.faceAngle.y = m.faceAngle.y + 0x8000
        play_sound(SOUND_ACTION_BONK, m.marioObj.header.gfx.cameraToObject)
        speed = -20
    end

    speed = speed * 0.9
    mario_set_forward_vel(m, speed)
    set_mario_particle_flags(m, PARTICLE_DUST, 0)
    set_anim_to_frame(m, m.actionTimer)

    if m.actionTimer < 15 then
        do_rosa_twirl_particles(m)
    elseif m.action == ACT_ROSA_ATTACK then
        m.action = ACT_ROSA_ACTION
    end

    if m.action == ACT_ROSA_ACTION and e.targetObj and m.input & INPUT_B_PRESSED ~= 0 then
        m.action = ACT_ROSA_ATTACK
        m.actionTimer = -1
    end

    if m.actionTimer > 20 then
        set_mario_action(m, ACT_IDLE, 0)
    end
end

---@param m MarioState
local function act_slingstar_launch(m)
    local e = gRosaStates[m.playerIndex]
    local o = m.usedObj
    local easeRate = 0.1
    local stepResult = perform_air_step(m, 0)
    if m.actionState < 2 then
        if not o then
            m.marioObj.header.gfx.animInfo.animID = -1
            return set_mario_action(m, ACT_FREEFALL, 0)
        end
        if m.actionTimer > rosaSlingStarCooldown then
            m.usedObj = nil
        end
        if m.actionState == 0 then
            if m.actionTimer == 0 then
                m.marioObj.header.gfx.animInfo.animID = -1
                mario_stop_riding_and_holding(m)
            end
            m.faceAngle.y = o.oMoveAngleYaw
            if m.input & INPUT_B_PRESSED ~= 0 then
                audio_sample_play(SOUND_ROSA_SLINGSTAR_CHARGE, m.pos, pause_check())
                o.oIntangibleTimer = rosaSlingStarCooldown
                o.oAction = 2 -- reset sling star
                m.actionTimer = 0
                m.actionState = 1
            end
        else
            smlua_anim_util_set_animation(m.marioObj, "jers_rosa_galaxy_spin_fly")
            m.marioBodyState.handState = MARIO_HAND_OPEN
            easeRate = 0.5
            if m.actionTimer >= 8 then
                audio_sample_play(SOUND_ROSA_SLINGSTAR_LAUNCH, m.pos, pause_check())
                if m.flags & MARIO_WING_CAP ~= 0 then
                    m.faceAngle.x = o.oMoveAnglePitch + 0x8000
                    m.forwardVel = 100
                    play_character_sound(m, CHAR_SOUND_YAHOO_WAHA_YIPPEE)
                    return set_mario_action(m, ACT_FLYING, 0)
                end
                m.actionTimer = -1
                e.slingSpeed = 100
                m.usedObj = nil
                m.actionState = 2
            end
        end
        if m.actionState == 0 or m.actionTimer < 8 then
            m.pos.x = math.lerp(m.pos.x, o.oPosX, easeRate)
            m.pos.y = math.lerp(m.pos.y, o.oPosY, easeRate)
            m.pos.z = math.lerp(m.pos.z, o.oPosZ, easeRate)
            m.forwardVel = 0
            m.vel.x = 0
            m.vel.y = 0
            m.vel.z = 0
        end
        set_mario_animation(m, MARIO_ANIM_GENERAL_FALL)
        m.faceAngle.x = o.oMoveAnglePitch
    else
        local anim = m.actionState == 3 and MARIO_ANIM_FORWARD_SPINNING or MARIO_ANIM_GENERAL_FALL
        set_mario_animation(m, anim)
        mario_set_forward_vel(m, m.forwardVel)
        if e.slingSpeed > 0 then
            m.forwardVel = e.slingSpeed * coss(m.faceAngle.x)
            m.vel.y = (e.slingSpeed * -sins(m.faceAngle.x))
            e.slingSpeed = 0
        end
        --local stepResult = common_air_action_step(m, ACT_TRIPLE_JUMP_LAND, anim, 0)
        if m.actionState == 2 then
            m.marioBodyState.handState = MARIO_HAND_OPEN
            m.faceAngle.x = radians_to_sm64(-math.atan(m.vel.y, m.forwardVel))
            set_mario_particle_flags(m, PARTICLE_DUST, 0)
            if m.vel.y <= 0 then
                set_anim_to_frame(m, 0)
                m.actionTimer = 0
                m.actionState = 3
            end
        elseif m.actionState == 3 then
            if m.marioObj.header.gfx.animInfo.animFrame % 30 == 0 then
                play_sound(SOUND_ACTION_SPIN, m.marioObj.header.gfx.cameraToObject)
            end
            m.faceAngle.x = 0
            if m.actionTimer > 10 then
                m.actionState = 4
            end
        end

        if stepResult == AIR_STEP_HIT_WALL then
            play_sound(SOUND_ACTION_HIT_2, m.marioObj.header.gfx.cameraToObject)
            set_mario_particle_flags(m, PARTICLE_VERTICAL_STAR, 0)
            set_mario_action(m, ACT_BACKWARD_AIR_KB, 0)
        elseif stepResult == AIR_STEP_LANDED then
            set_mario_action(m, ACT_TRIPLE_JUMP_LAND, 0)
        end

        if m.actionState > 2 then
            update_air_without_turn(m)
            if m.input & INPUT_Z_PRESSED ~= 0 then
                m.marioObj.header.gfx.angle.x = 0
                return set_mario_action(m, ACT_GROUND_POUND, 0)
            end
        end
    end
    m.peakHeight = m.pos.y
    m.marioObj.header.gfx.angle.x = m.faceAngle.x + (m.actionState < 3 and 0x4000 or 0)
end

local rosaArgDefines = {
    [ARG_GALAXY_SPIN_AIR] = act_galaxy_spin_air,
    [ARG_GALAXY_SPIN_FAST] = act_galaxy_spin_air,
    [ARG_GALAXY_SPIN_GROUND] = act_galaxy_spin_ground,
    [ARG_SLINGSTAR_LAUNCH] = act_slingstar_launch,
    --[ARG_CREATE_SLING_STAR] = act_create_sling_star,
}
local function act_rosa_action(m)
    rosaArgDefines[m.actionArg](m)
    m.actionTimer = m.actionTimer + 1
    return 0
end
hook_mario_action(ACT_ROSA_ACTION, act_rosa_action)
local function act_rosa_attack(m)
    rosaArgDefines[m.actionArg](m)
    m.actionTimer = m.actionTimer + 1
    return 0
end
hook_mario_action(ACT_ROSA_ATTACK, act_rosa_attack, INT_KICK)

local spinActions = {
    [ACT_BACKFLIP] = true,
    [ACT_LONG_JUMP] = true,
    [ACT_TWIRLING] = true,
}

local function rosa_update(m)
    local e = gRosaStates[m.playerIndex]
    -- galaxy spin extra conditions then
    if spinActions[m.action] and m.input & INPUT_B_PRESSED ~= 0 then
        set_mario_action(m, ACT_ROSA_ATTACK, ARG_GALAXY_SPIN_AIR)
    end

    --[[ sparkles on wand
    if m.marioBodyState.handState == MARIO_HAND_PEACE_SIGN then
        local wandPos = get_rosa_wand_pos(m)
        spawn_non_sync_object(id_bhvSparkle, E_MODEL_SPARKLES_ANIMATION, wandPos.x, wandPos.y - 40, wandPos.z, function(o)
            obj_scale(o, 0.5)
        end)
    end]]

    -- targetting
    e.targetObj = (m.controller.buttonDown & L_TRIG ~= 0 and m.action & ACT_FLAG_INTANGIBLE == 0 and e.starbits > 0) and rosa_find_target(m) or nil

    -- grabbing
    if m.action == ACT_ROSA_ATTACK and m.actionArg <= 2 and m.actionTimer == 1 then
        for victim in pairs(rosaGrabTypes) do
            local nearestGrabbable = obj_get_nearest_object_with_behavior_id(m.marioObj, victim)
            if nearestGrabbable and dist_between_objects(m.marioObj, nearestGrabbable) <= rosaGrabRange and nearestGrabbable.oHeldState ~= HELD_HELD then
                rosa_gravity_grab_init(m, nearestGrabbable)
            end
        end
    end
    if e.grabbedObj.active and e.grabbedObj.obj then
        rosa_gravity_grab_loop(m, e.grabbedObj.obj)
    end

    -- sling star
    if m.controller.buttonPressed & X_BUTTON ~= 0
    and e.slingStarPieces == 5 -- remove this line for infinite fun
    and m.action & ACT_FLAG_INTANGIBLE == 0
    then
        e.slingStarPieces = 0
        if m.playerIndex == 0 then
            spawn_sync_object(id_bhvSlingStar, E_MODEL_SLINGSTAR, m.pos.x, m.pos.y + 300, m.pos.z, function(o)
                o.oMoveAngleYaw = m.intendedYaw
                o.oMoveAnglePitch = (m.intendedMag/32 * 0x2000) - 0x4000
                o.parentObj = nil
                o.oIntangibleTimer = 0
            end)
        end
    end
    if m.action == ACT_ROSA_ACTION and m.actionArg == ARG_SLINGSTAR_LAUNCH and m.actionState > 2 and m.input & INPUT_B_PRESSED ~= 0 then
        m.actionTimer = -1
        set_mario_action(m, ACT_ROSA_ATTACK, ARG_GALAXY_SPIN_AIR)
    end
end

local function rosa_set_action(m)
    local e = gRosaStates[m.playerIndex]

    if e.isShooting then
        e.isShooting = false
    end
end

local function rosa_before_set_action(m, act)
    local e = gRosaStates[m.playerIndex]
    -- galaxy spin
    if (
    act == ACT_MOVE_PUNCHING or
    act == ACT_PUNCHING or
    (e.targetObj and act == ACT_DIVE and m.action & ACT_FLAG_AIR == 0)
    ) then
        if m.input & INPUT_A_DOWN ~= 0 then
            return set_mario_action(m, ACT_ROSA_ATTACK, ARG_GALAXY_SPIN_FAST)
        else
            return set_mario_action(m, ACT_ROSA_ATTACK, ARG_GALAXY_SPIN_GROUND)
        end
    elseif act == ACT_JUMP_KICK and not e.isShooting then
        return set_mario_action(m, ACT_ROSA_ATTACK, ARG_GALAXY_SPIN_FAST)
    elseif (act == ACT_DIVE and ((m.input & INPUT_A_DOWN == 0)) and m.action & ACT_FLAG_AIR ~= 0) and m.action ~= ACT_GROUND_POUND then
        return set_mario_action(m, ACT_ROSA_ATTACK, ARG_GALAXY_SPIN_AIR)
    end
end

local function rosa_interact(m, o, type)
    if m.action == ACT_ROSA_ATTACK and m.actionArg <= 2 then
        if obj_has_behavior_id(o, id_bhvChuckya) ~= 0 then
            o.oAction = 2
            obj_init_animation(o, 2)
            o.oVelY = 50
            o.oForwardVel = 10
            o.oMoveAngleYaw = m.faceAngle.y
            m.forwardVel = -20
            play_sound(SOUND_ACTION_BOUNCE_OFF_OBJECT, m.marioObj.header.gfx.cameraToObject)
            set_mario_particle_flags(m, PARTICLE_TRIANGLE, 0)
        end
        if obj_has_behavior_id(o, id_bhvKingBobomb) ~= 0 and o.oAction == 2 then
            o.oAction = 4
            obj_init_animation(o, 2)
            o.oVelY = 50
            o.oForwardVel = 20
            o.oMoveAngleYaw = m.faceAngle.y
            m.forwardVel = -30
            play_sound(SOUND_ACTION_BOUNCE_OFF_OBJECT, m.marioObj.header.gfx.cameraToObject)
            set_mario_particle_flags(m, PARTICLE_TRIANGLE, 0)
        end
    end
end

local replaceCoinSound = false
local replaceRedSound = false
local function rosa_allow_interact(m, o, type)
    local e = gRosaStates[m.playerIndex]
    if obj_has_model_extended(o, E_MODEL_STARBIT_COIN) ~= 0 and type == INTERACT_COIN then
        replaceCoinSound = true
    end
    if e.slingStarPieces < 5 and
    --obj_has_model_extended(o, E_MODEL_SLINGSTAR_PIECE) ~= 0
    (obj_has_behavior_id(o, id_bhvRedCoin) ~= 0 or
    obj_has_behavior_id(o, id_bhvCoinsRedCoin) ~= 0)
    then
        e.slingStarPieces = e.slingStarPieces + 1
        e.hudSlingTimer = rosaSlingHudTimerMax
        if e.slingStarPieces == 5 and m.playerIndex == 0 then
            e.hudSlingRot = 0x10000 / 0.8
            audio_sample_play(SOUND_ROSA_SLINGSTAR_FINISH, m.pos, pause_check())
            replaceRedSound = true
        end
    end
end

local function rosa_sound(id)
    local m = gMarioStates[0]
    local e = gRosaStates[m.playerIndex]
    if (id == SOUND_GENERAL_COIN or id == SOUND_GENERAL_COIN_WATER) and replaceCoinSound then
        audio_sample_play(SOUND_ROSA_STARBIT_COLLECT, m.pos, pause_check())
        e.starbits = e.starbits + 1
        replaceCoinSound = false
        return NO_SOUND
    end
    if (id == SOUND_MENU_COLLECT_RED_COIN
    or id == SOUND_MENU_COLLECT_RED_COIN + 0x10000
    or id == SOUND_MENU_COLLECT_RED_COIN + 0x20000
    or id == SOUND_MENU_COLLECT_RED_COIN + 0x30000
    or id == SOUND_MENU_COLLECT_RED_COIN + 0x40000
    or id == SOUND_MENU_COLLECT_RED_COIN + 0x50000
    or id == SOUND_MENU_COLLECT_RED_COIN + 0x60000
    or id == SOUND_MENU_COLLECT_RED_COIN + 0x70000)
    and replaceRedSound then
        replaceRedSound = false
        return NO_SOUND
    end
end

local function rosa_hud()
    local m = gMarioStates[0]
    local e = gRosaStates[m.playerIndex]
    if gNetworkPlayers[0].currActNum == 99 or m.action == ACT_INTRO_CUTSCENE or obj_get_first_with_behavior_id(id_bhvActSelector) or _G.charSelect.is_menu_open() then return end
    djui_hud_set_resolution(RESOLUTION_N64)
    djui_hud_set_color(255, 255, 255, 255)
    djui_hud_set_font(FONT_HUD)
    local width = djui_hud_get_screen_width()
    local height = 240

    if gHudDisplay.flags & HUD_DISPLAY_FLAGS_COIN_COUNT ~= 0 then
        local starbitX = width/2 + 9
        local starbitY = 34
        djui_hud_render_texture(TEX_ROSA_STARBIT, starbitX, starbitY, 1, 1)
        djui_hud_print_text("@", starbitX + 15, starbitY, 1, 1)
        djui_hud_print_text(tostring(e.starbits), starbitX + 28.5, starbitY, 1, 1)
    end

    local ScreenPos = gVec3fZero{}
    if e.targetObj then
        local targetPos = {x = e.targetObj.oPosX, y = e.targetObj.oPosY, z = e.targetObj.oPosZ}
        djui_hud_world_pos_to_screen_pos(targetPos, ScreenPos)
        local pointerScale = -1500/ScreenPos.z
        djui_hud_set_rotation(get_global_timer() * -0x800, 0.5, 0.5)
        djui_hud_render_texture(TEX_ROSA_TARGET_POITNER, ScreenPos.x - (8 * pointerScale), ScreenPos.y - (8 * pointerScale), pointerScale, pointerScale)
    end

    local slingX = (width/2) - 16
    local slingY = height + 2 - e.hudSlingOffset
    local slingTarget = (e.slingStarPieces == 0 and e.hudSlingTimer == 0) and 0 or 36
    e.hudSlingOffset = math.lerp(e.hudSlingOffset, slingTarget, 0.2)
    if e.hudSlingTimer > 0 and e.slingStarPieces == 0 then e.hudSlingTimer = e.hudSlingTimer - 1 end
    if e.hudSlingRot > 1 then
        e.hudSlingRot = e.hudSlingRot * 0.8
    elseif e.hudSlingRot ~= 0 then
        e.hudSlingRot = 0
    end
    djui_hud_set_rotation(e.hudSlingRot, 0.5, 0.5)
    djui_hud_render_texture_tile(TEX_ROSA_STAR_PIECES, slingX, slingY, 1, 1, e.slingStarPieces * 32, 0, 32, 32)
    djui_hud_set_rotation(0, 0.5, 0.5)
end

_G.charSelect.character_hook_moveset(CT_ROSA, HOOK_MARIO_UPDATE, rosa_update)
_G.charSelect.character_hook_moveset(CT_ROSA, HOOK_ON_SET_MARIO_ACTION, rosa_set_action)
_G.charSelect.character_hook_moveset(CT_ROSA, HOOK_BEFORE_SET_MARIO_ACTION, rosa_before_set_action)
_G.charSelect.character_hook_moveset(CT_ROSA, HOOK_ON_INTERACT, rosa_interact)
_G.charSelect.character_hook_moveset(CT_ROSA, HOOK_ALLOW_INTERACT, rosa_allow_interact)
_G.charSelect.character_hook_moveset(CT_ROSA, HOOK_ON_PLAY_SOUND, rosa_sound)
_G.charSelect.character_hook_moveset(CT_ROSA, HOOK_ON_HUD_RENDER_BEHIND, rosa_hud)