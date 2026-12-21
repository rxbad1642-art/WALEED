// Config.mm — حفظ/تحميل الإعدادات
#include "Config.h"
#import <Foundation/Foundation.h>

HackCfg gCfg = {
    /*espOn*/ true, /*espBox*/ true, /*espName*/ false, /*espDist*/ true,
    /*espLine*/ false, /*espHealth*/ true,
    /*espMaxDist*/ 300.f, /*espTeamFilter*/ 1,
    /*aimOn*/ false, /*aimFov*/ 90.f, /*aimSmooth*/ 4.f, /*aimBone*/ 0,
    /*freeCam*/ false, /*freeCamSpeed*/ 8.f,
    /*speedOn*/ false, /*speedMul*/ 2.f
};

static NSString *const kKey = @"oxidehack.cfg.v1";

void cfgLoad(void) {
    NSDictionary *d = [[NSUserDefaults standardUserDefaults] dictionaryForKey:kKey];
    if (!d) return;
    gCfg.espOn        = [d[@"espOn"] boolValue];
    gCfg.espBox       = [d[@"espBox"] boolValue];
    gCfg.espName      = [d[@"espName"] boolValue];
    gCfg.espDist      = [d[@"espDist"] boolValue];
    gCfg.espLine      = [d[@"espLine"] boolValue];
    gCfg.espHealth    = [d[@"espHealth"] boolValue];
    gCfg.espMaxDist   = [d[@"espMaxDist"] floatValue];
    gCfg.espTeamFilter= [d[@"espTeamFilter"] intValue];
    gCfg.aimOn        = [d[@"aimOn"] boolValue];
    gCfg.aimFov       = [d[@"aimFov"] floatValue];
    gCfg.aimSmooth    = [d[@"aimSmooth"] floatValue];
    gCfg.aimBone      = [d[@"aimBone"] intValue];
    gCfg.freeCam      = [d[@"freeCam"] boolValue];
    gCfg.freeCamSpeed = [d[@"freeCamSpeed"] floatValue];
    gCfg.speedOn      = [d[@"speedOn"] boolValue];
    gCfg.speedMul     = [d[@"speedMul"] floatValue];
}

void cfgSave(void) {
    NSDictionary *d = @{
        @"espOn": @(gCfg.espOn), @"espBox": @(gCfg.espBox), @"espName": @(gCfg.espName),
        @"espDist": @(gCfg.espDist), @"espLine": @(gCfg.espLine), @"espHealth": @(gCfg.espHealth),
        @"espMaxDist": @(gCfg.espMaxDist), @"espTeamFilter": @(gCfg.espTeamFilter),
        @"aimOn": @(gCfg.aimOn), @"aimFov": @(gCfg.aimFov), @"aimSmooth": @(gCfg.aimSmooth),
        @"aimBone": @(gCfg.aimBone), @"freeCam": @(gCfg.freeCam), @"freeCamSpeed": @(gCfg.freeCamSpeed),
        @"speedOn": @(gCfg.speedOn), @"speedMul": @(gCfg.speedMul)
    };
    [[NSUserDefaults standardUserDefaults] setObject:d forKey:kKey];
    [[NSUserDefaults standardUserDefaults] synchronize];
}
