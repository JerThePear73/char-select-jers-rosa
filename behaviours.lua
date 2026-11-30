if not _G.charSelectExists then return end

local function bhv_starbit_proj_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    o.oTimer = 0
    o.oForwardVel = 1
    o.oVelY = 1
    o.oGravity = 0
    o.hitboxRadius = 50
    o.hitboxHeight = 20
    o.oMoveAngleYaw     = obj_angle_to_object(o, o.parentObj)
    o.oMoveAnglePitch   = obj_pitch_to_object(o, o.parentObj)
    o.oAnimState = math.random(0, 5)
    obj_set_model_extended(o, E_MODEL_STARBIT_PROJECTILE)
    audio_sample_play(SOUND_ROSA_STARBIT_SHOOT, {x = o.oPosX, y = o.oPosY, z = o.oPosZ}, pause_check())
end
local function bhv_starbit_proj_loop(o)
    local speed = 100
    o.oFaceAnglePitch   = o.oFaceAnglePitch + 0x1000
    o.oFaceAngleRoll    = o.oFaceAngleRoll + 0x1000

    o.oMoveAngleYaw     = obj_angle_to_object(o, o.parentObj) -- homes in on target
    o.oMoveAnglePitch   = obj_pitch_to_object(o, o.parentObj)

    spawn_non_sync_object(id_bhvShrinkParticle, E_MODEL_WHITE_PARTICLE, o.oPosX, o.oPosY, o.oPosZ, function(trail)
        trail.oBehParams = 1
    end)

    local step = object_step_without_floor_orient()
    if step & OBJ_COL_FLAG_GROUNDED ~= 0 or step & OBJ_COL_FLAG_HIT_WALL ~= 0 or o.oVelY == 0 then
        audio_sample_play(SOUND_ROSA_STARBIT_MISS, {x = o.oPosX, y = o.oPosY, z = o.oPosZ}, pause_check())
        o.oAction = 1
    else
        o.oForwardVel = speed * coss(o.oMoveAnglePitch)
        o.oVelY = speed * -sins(o.oMoveAnglePitch)
    end

    local targetDist = 0x20000
    for key in pairs(rosaAttackTypes) do
        local hitObj = cur_obj_nearest_object_with_behavior(get_behavior_from_id(key))
        if hitObj ~= nil then
            local dist = dist_between_objects(o, hitObj)
            if dist < targetDist then
                targetDist = dist
            end
            if obj_check_hitbox_overlap(o, hitObj) then
                hitObj.oInteractStatus = hitObj.oInteractStatus | INT_STATUS_WAS_ATTACKED | INT_STATUS_INTERACTED
                audio_sample_play(SOUND_ROSA_STARBIT_HIT, {x = o.oPosX, y = o.oPosY, z = o.oPosZ}, pause_check())
                o.oAction = 1
            end
        end
    end

    if o.oAction == 1 then
        spawn_mist_particles()
        obj_mark_for_deletion(o)
    end
end
id_bhvStarbitProjectile = hook_behavior(nil, OBJ_LIST_GENACTOR, true, bhv_starbit_proj_init, bhv_starbit_proj_loop, "bhvStarbitProjectile")

---@param o Object
local function bhv_sling_star_init(o)
    o.oFlags = OBJ_FLAG_UPDATE_GFX_POS_AND_ANGLE
    o.oTimer = rosaSlingStarCooldown
    o.oGravity = 0
    o.oAction = 0
    o.hitboxRadius = 150
    o.hitboxHeight = 150
    o.hitboxDownOffset = o.hitboxHeight/2
    spawn_mist_particles()
    audio_sample_play(SOUND_ROSA_SLINGSTAR_APPEAR, {x = o.oPosX, y = o.oPosY, z = o.oPosZ}, pause_check())
    obj_scale(o, 1.25)
    o.oCapUnkF4 = 0
end
local function bhv_sling_star_loop(o)
    local nearestMario = obj_get_nearest_object_with_behavior_id(o, id_bhvMario)
    local m = get_mario_state_from_object(nearestMario)
    local cooldownAdd = 30

    if o.oAction == 0 then
        o.oCapUnkF4 = 0
        if obj_check_hitbox_overlap(o, m.marioObj) and o.oIntangibleTimer == 0
        --and not o.parentObj
        and not (m.action == ACT_ROSA_ACTION and m.actionArg == ARG_SLINGSTAR_LAUNCH and m.actionState < 2)
        and m.action & ACT_FLAG_INTANGIBLE == 0 then
            --o.parentObj = obj_get_nearest_object_with_behavior_id(o, id_bhvMario)
            m.usedObj = o
            m.actionTimer = 0
            set_mario_action(m, ACT_ROSA_ACTION, 3)
            m.actionState = 0
            o.oIntangibleTimer = rosaSlingStarCooldown + cooldownAdd
            o.oAction = 1
        end
    elseif o.oAction == 1 then
        o.oCapUnkF4 = 0x400
        if o.oIntangibleTimer == cooldownAdd or not (m.action == ACT_ROSA_ACTION and m.actionArg == ARG_SLINGSTAR_LAUNCH) then
            --o.oIntangibleTimer = rosaSlingStarCooldown
            o.oAction = 0
        end
    elseif o.oAction == 2 then
        if o.oIntangibleTimer == rosaSlingStarCooldown then
            o.oCapUnkF4 = 0x2000
        elseif o.oIntangibleTimer < rosaSlingHudTimerMax - 10 then
            o.oCapUnkF4 = o.oCapUnkF4 * 0.9
        end
        if o.oCapUnkF4 < 600 then
            --o.oTimer = 0
            o.oAction = 0
            --o.parentObj = nil
        end
    end

    o.oFaceAngleRoll = o.oFaceAngleRoll + 0x400 + o.oCapUnkF4
    o.oFaceAnglePitch = o.oMoveAnglePitch
    o.oFaceAngleYaw = o.oMoveAngleYaw
end
id_bhvSlingStar = hook_behavior(nil, OBJ_LIST_GENACTOR, true, bhv_sling_star_init, bhv_sling_star_loop, "bhvSlingStar")