// Entry.mm — نقطة الدخول (تُنفَّذ لحظة تحميل الـ dylib)
#import <UIKit/UIKit.h>
#include "ESP.h"
#include "Game.h"
#include "Il2Cpp.h"
#include "Config.h"

static int sTries = 0;

static void boot(void) {
    if (!IL2::init()) {
        if (++sTries < 20) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)),
                           dispatch_get_main_queue(), ^{ boot(); });
        }
        return;
    }
    cfgLoad();
    Game_init();
    Game_installHooks();
    ESP_start();
    NSLog(@"[OXH] ready — iOS %@", [[UIDevice currentDevice] systemVersion]);
}

__attribute__((constructor)) static void oxide_entry(void) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.2 * NSEC_PER_SEC)),
                   dispatch_get_main_queue(), ^{ boot(); });
}
