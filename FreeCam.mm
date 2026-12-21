// FreeCam.mm — كاميرا حرة: نفصل الكاميرا عن اللاعب ونحرّكها بالسحب/التقريب
#include "ESP.h"
#include "Game.h"
#include "Config.h"
#include <math.h>

static bool   sAttached = false;
static void  *sOldParent = nullptr;
static Vec3   sPos{0, 0, 0};
static float  sYaw = 0, sPitch = 0;
static float  sMoveFwd = 0, sMoveRight = 0, sMoveUp = 0;  // من اللمس
static UIView *sTouch = nil;

static void applyNow(void) {
    if (!gCfg.freeCam) return;
    // دوران
    Game_setCameraRotation(sYaw, sPitch);
    // إزاحة أفقية بحسب اتجاه النظر
    float ry = sYaw * (float)M_PI / 180.f;
    float fx = sinf(ry), fz = cosf(ry);
    float rx = cosf(ry), rz = -sinf(ry);
    sPos.x += (fx * sMoveFwd + rx * sMoveRight) * gCfg.freeCamSpeed * 0.02f;
    sPos.z += (fz * sMoveFwd + rz * sMoveRight) * gCfg.freeCamSpeed * 0.02f;
    sPos.y += sMoveUp * gCfg.freeCamSpeed * 0.02f;
    Game_setCameraPos(sPos);
    sMoveFwd = sMoveRight = sMoveUp = 0;
}

@interface FreeCamTouchView : UIView
@end

@implementation FreeCamTouchView {
    CGPoint _last;
    CGFloat _pinchStart;
    BOOL _pinching;
}

- (instancetype)initWithFrame:(CGRect)f {
    if ((self = [super initWithFrame:f])) {
        self.backgroundColor = [UIColor clearColor];
        self.multipleTouchEnabled = YES;
        UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(onPan:)];
        pan.maximumNumberOfTouches = 2;
        [self addGestureRecognizer:pan];
        UIPinchGestureRecognizer *pin = [[UIPinchGestureRecognizer alloc] initWithTarget:self action:@selector(onPinch:)];
        [self addGestureRecognizer:pin];
    }
    return self;
}

- (void)onPan:(UIPanGestureRecognizer *)g {
    if (!gCfg.freeCam) return;
    CGPoint t = [g translationInView:self];
    if (g.state == UIGestureRecognizerStateBegan) { _last = t; return; }
    if (g.state == UIGestureRecognizerStateChanged) {
        float dx = (float)(t.x - _last.x), dy = (float)(t.y - _last.y);
        _last = t;
        sYaw   += dx * 0.18f;
        sPitch -= dy * 0.18f;
        if (sPitch > 89.f) sPitch = 89.f;
        if (sPitch < -89.f) sPitch = -89.f;
        // سحب بإصبعين للأمام/الخلف
        if (g.numberOfTouches == 2) sMoveFwd += -dy * 0.15f;
    }
}

- (void)onPinch:(UIPinchGestureRecognizer *)g {
    if (!gCfg.freeCam) return;
    if (g.state == UIGestureRecognizerStateBegan) { _pinchStart = g.scale; return; }
    if (g.state == UIGestureRecognizerStateChanged) {
        float d = (float)(g.scale - _pinchStart);
        _pinchStart = g.scale;
        sMoveFwd += d * 6.f;
    }
}
@end

static void ensureTouchView(void) {
    if (sTouch) return;
    UIWindow *w = Oxide_overlayWindow();
    if (!w || !w.rootViewController) return;
    sTouch = [[FreeCamTouchView alloc] initWithFrame:w.rootViewController.view.bounds];
    sTouch.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    sTouch.userInteractionEnabled = NO;
    [w.rootViewController.view addSubview:sTouch];
}

// تُنادى من الـ tick (main thread)
void FreeCam_onTick(void) {
    if (!gCfg.freeCam) {
        if (sAttached) {
            Game_setCameraParent(sOldParent);   // رجّع الكاميرا لمكانها
            sAttached = false;
        }
        if (sTouch) sTouch.userInteractionEnabled = NO;
        return;
    }
    ensureTouchView();
    if (sTouch) sTouch.userInteractionEnabled = YES;

    if (!sAttached) {
        // نحفظ الوضع الحالي ونفصل الكاميرا
        if (Game_cameraPos(&sPos)) {
            Game_getCameraRotation(&sYaw, &sPitch);
            Game_setCameraParent(nullptr);
            sAttached = true;
        }
        return;   // نحسب من الفريم الجاي
    }
    applyNow();
}
