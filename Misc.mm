// Misc.mm — تسريع الحركة (Time.timeScale) + أدوات مساعدة
#include "ESP.h"
#include "Game.h"
#include "Il2Cpp.h"
#include "Config.h"

static void *mSetTimeScale = nullptr;
static bool  sResolved = false;

void Misc_onTick(void) {
    if (!gCfg.speedOn) {
        // نرجّع الوضع الطبيعي
        if (!sResolved) {
            void *kTime = IL2::klass("UnityEngine", "Time");
            if (kTime) mSetTimeScale = IL2::method(kTime, "set_timeScale", 1);
            sResolved = true;
        }
        if (mSetTimeScale) ((void (*)(float, void *))IL2::methodPtr(mSetTimeScale))(1.0f, mSetTimeScale);
        return;
    }
    if (!sResolved) {
        void *kTime = IL2::klass("UnityEngine", "Time");
        if (kTime) mSetTimeScale = IL2::method(kTime, "set_timeScale", 1);
        sResolved = true;
    }
    if (mSetTimeScale) {
        float v = gCfg.speedMul;
        if (v < 1.f) v = 1.f;
        if (v > 10.f) v = 10.f;
        ((void (*)(float, void *))IL2::methodPtr(mSetTimeScale))(v, mSetTimeScale);
    }
}
