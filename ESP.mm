// ESP.mm — نافذة الأوفرلاي + رسم الصناديق/الأسماء/المسافة
#import <UIKit/UIKit.h>
#import <os/lock.h>
#include "Game.h"
#include "Config.h"
#include "ESP.h"

#define MAX_SNAP 256

static Ent   gSnap[MAX_SNAP];
static int   gSnapCount = 0;
static os_unfair_lock gLock = OS_UNFAIR_LOCK_INIT;

static UIWindow *gWin = nil;
static OxideESPView *gDraw = nil;

// ---------- استقبال snapshot من هوك الفريم (Unity thread) ----------
extern "C" void oxide_onFrame(const Ent *ents, int count, uintptr_t local) {
    int n = count > MAX_SNAP ? MAX_SNAP : count;
    os_unfair_lock_lock(&gLock);
    memcpy(gSnap, ents, sizeof(Ent) * n);
    gSnapCount = n;
    os_unfair_lock_unlock(&gLock);
}

@implementation OxideESPView
- (BOOL)isOpaque { return NO; }

- (void)drawRect:(CGRect)rect {
    if (!gCfg.espOn) return;
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (!ctx) return;
    float uw = 0, uh = 0;
    Game_getScreenSize(&uw, &uh);
    if (uw <= 0 || uh <= 0) return;

    CGFloat vw = self.bounds.size.width, vh = self.bounds.size.height;
    if (vw < 2 || vh < 2) return;
    CGFloat sx = vw / uw, sy = vh / uh;

    static Ent local[MAX_SNAP];
    os_unfair_lock_lock(&gLock);
    int n = gSnapCount;
    memcpy(local, gSnap, sizeof(Ent) * n);
    os_unfair_lock_unlock(&gLock);
    if (n <= 0) return;

    UIGraphicsPushContext(ctx);
    for (int i = 0; i < n; ++i) {
        Ent &e = local[i];
        if (e.isLocal) continue;
        if (gCfg.espMaxDist > 0 && e.dist > gCfg.espMaxDist) continue;
        if (gCfg.espTeamFilter && e.team != 0 && e.team != 1) continue;

        Vec2 sh, sf;
        if (!Game_w2s(e.head, &sh)) continue;
        if (!Game_w2s(e.feet, &sf)) continue;

        CGFloat hx = sh.x * sx, hy = vh - sh.y * sy;
        CGFloat fx = sf.x * sx, fy = vh - sf.y * sy;
        CGFloat h = fy - hy;
        if (h < 6 || h > vh * 1.6) continue;
        CGFloat w = h * 0.42f;
        CGRect box = CGRectMake(fx - w / 2, hy, w, h);

        if (gCfg.espBox) {
            CGContextSetStrokeColorWithColor(ctx, [UIColor colorWithRed:0.20 green:1.0 blue:0.55 alpha:0.95].CGColor);
            CGContextSetLineWidth(ctx, 1.4);
            CGContextStrokeRect(ctx, box);
        }
        if (gCfg.espHealth) {
            CGFloat p = e.hp <= 0 ? 0 : (e.hp > 100 ? 1 : e.hp / 100.0);
            CGRect bar = CGRectMake(box.origin.x - 4, box.origin.y, 2.5, box.size.height);
            CGContextSetFillColorWithColor(ctx, [[UIColor blackColor] colorWithAlphaComponent:0.45].CGColor);
            CGContextFillRect(ctx, bar);
            CGContextSetFillColorWithColor(ctx, [UIColor colorWithRed:1 - p green:p blue:0.15 alpha:0.95].CGColor);
            CGContextFillRect(ctx, CGRectMake(bar.origin.x, bar.origin.y + bar.size.height * (1 - p),
                                              bar.size.width, bar.size.height * p));
        }
        if (gCfg.espLine) {
            CGContextSetStrokeColorWithColor(ctx, [UIColor colorWithRed:0.2 green:1.0 blue:0.55 alpha:0.5].CGColor);
            CGContextSetLineWidth(ctx, 1.0);
            CGContextMoveToPoint(ctx, vw / 2, vh);
            CGContextAddLineToPoint(ctx, fx, fy);
            CGContextStrokePath(ctx);
        }
        if (gCfg.espName || gCfg.espDist) {
            NSString *txt = nil;
            if (gCfg.espName && gCfg.espDist) txt = [NSString stringWithFormat:@"%s  [%.0fm]", e.name, e.dist];
            else if (gCfg.espName) txt = [NSString stringWithUTF8String:e.name];
            else txt = [NSString stringWithFormat:@"%.0fm", e.dist];
            NSDictionary *attr = @{ NSFontAttributeName : [UIFont boldSystemFontOfSize:10],
                                    NSForegroundColorAttributeName : [UIColor colorWithRed:0.85 green:1 blue:0.9 alpha:1] };
            [txt drawAtPoint:CGPointMake(box.origin.x, box.origin.y - 13) withAttributes:attr];
        }
    }
    UIGraphicsPopContext();
}
@end

// نافذة تمرّر اللمس — الأوفرلاي ما يأكل لمسات اللعبة
@interface OxideWindow : UIWindow @end
@implementation OxideWindow
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *v = [super hitTest:point withEvent:event];
    if (v == self || v == self.rootViewController.view) return nil;
    return v;
}
@end

@interface OxideTicker : NSObject
@property (nonatomic, strong) CADisplayLink *link;
+ (instancetype)shared;
- (void)tick:(CADisplayLink *)l;
@end

@implementation OxideTicker
+ (instancetype)shared {
    static OxideTicker *s = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ s = [OxideTicker new]; });
    return s;
}
- (void)tick:(CADisplayLink *)l {
    [gDraw setNeedsDisplay];
    FreeCam_onTick();
    Misc_onTick();
}
@end

extern UIView *OxideMenu_create(void);

UIWindow *Oxide_overlayWindow(void) { return gWin; }

void ESP_start(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (!gWin) {
            UIWindowScene *scene = nil;
            for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
                if ([s isKindOfClass:[UIWindowScene class]] &&
                    s.activationState == UISceneActivationStateForegroundActive) { scene = (UIWindowScene *)s; break; }
            }
            gWin = scene ? [[OxideWindow alloc] initWithWindowScene:scene]
                         : [[OxideWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
            gWin.backgroundColor = [UIColor clearColor];
            gWin.windowLevel = UIWindowLevelAlert + 100;
            UIViewController *vc = [UIViewController new];
            vc.view.backgroundColor = [UIColor clearColor];
            gWin.rootViewController = vc;

            gDraw = [[OxideESPView alloc] initWithFrame:gWin.bounds];
            gDraw.backgroundColor = [UIColor clearColor];
            gDraw.userInteractionEnabled = NO;
            gDraw.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
            [vc.view addSubview:gDraw];

            UIView *menu = OxideMenu_create();
            [vc.view addSubview:menu];
            gWin.hidden = NO;
        }
        OxideTicker *t = [OxideTicker shared];
        if (!t.link) {
            t.link = [CADisplayLink displayLinkWithTarget:t selector:@selector(tick:)];
            t.link.preferredFramesPerSecond = 60;
            [t.link addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
        }
    });
}
