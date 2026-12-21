// Aim.mm — Aim Assist / AimBot (يدوّر الكاميرا على أقرب هدف داخل دائرة الـ FOV)
#include "ESP.h"
#include "Game.h"
#include "Config.h"
#include <math.h>

static float norm180(float a) {
    while (a > 180.f) a -= 360.f;
    while (a < -180.f) a += 360.f;
    return a;
}

static float wrap180(float a) {
    return norm180(a);
}

void Aim_onFrame(const Ent *ents, int count, uintptr_t local) {
    if (!gCfg.aimOn || !ents || count <= 0 || !local) return;
    Game_getScreenSize(nullptr, nullptr);

    float bestDist = 1e9f;
    const Ent *best = nullptr;
    for (int i = 0; i < count; ++i) {
        const Ent &e = ents[i];
        if (e.isLocal) continue;
        if (gCfg.espMaxDist > 0 && e.dist > gCfg.espMaxDist) continue;
        Vec2 s;
        if (!Game_w2s(gCfg.aimBone == 0 ? e.head : Vec3{e.feet.x, e.feet.y + 1.15f, e.feet.z}, &s)) continue;
        float w = 0, h = 0;
        Game_getScreenSize(&w, &h);
        if (w <= 0) continue;
        // مسافة الهدف من مركز الشاشة بالبكسل
        float dx = s.x - w * 0.5f, dy = s.y - h * 0.5f;
        float d = sqrtf(dx * dx + dy * dy);
        if (d > gCfg.aimFov) continue;
        if (d < bestDist) { bestDist = d; best = &e; }
    }
    if (!best) return;

    Vec3 camPos;
    if (!Game_cameraPos(&camPos)) return;
    Vec3 tgt = (gCfg.aimBone == 0) ? best->head : Vec3{best->feet.x, best->feet.y + 1.15f, best->feet.z};

    float dx = tgt.x - camPos.x, dy = tgt.y - camPos.y, dz = tgt.z - camPos.z;
    float horiz = sqrtf(dx * dx + dz * dz);
    if (horiz < 0.05f) return;

    float wantYaw   = atan2f(dx, dz) * 180.f / (float)M_PI;
    float wantPitch = -atan2f(dy, horiz) * 180.f / (float)M_PI;

    float curYaw = 0, curPitch = 0;
    Game_getCameraRotation(&curYaw, &curPitch);

    float k = gCfg.aimSmooth <= 0.1f ? 1.f : (1.f / gCfg.aimSmooth);
    if (k > 1.f) k = 1.f;

    float nYaw   = curYaw + wrap180(wantYaw - curYaw) * k;
    float nPitch = curPitch + wrap180(wantPitch - curPitch) * k;
    if (nPitch > 85.f) nPitch = 85.f;
    if (nPitch < -85.f) nPitch = -85.f;

    Game_setCameraRotation(nYaw, nPitch);
}
