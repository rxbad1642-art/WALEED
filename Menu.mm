// Menu.mm — لوحة التحكم العائمة (سحب + سويتشات + سلايدرات)
#import <UIKit/UIKit.h>
#include "ESP.h"
#include "Config.h"

static UILabel *lbl(NSString *t, CGFloat sz, UIColor *c) {
    UILabel *l = [UILabel new];
    l.text = t;
    l.font = [UIFont systemFontOfSize:sz weight:UIFontWeightMedium];
    l.textColor = c;
    return l;
}

@interface OxideMenu : UIView
@end

@implementation OxideMenu {
    UIView *_panel;
    UIStackView *_stack;
    UIButton *_floating;
    BOOL _collapsed;
}

- (instancetype)initWithFrame:(CGRect)f {
    if ((self = [super initWithFrame:f])) {
        self.backgroundColor = [UIColor clearColor];
        self.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [self buildPanel];
        [self buildFloating];
    }
    return self;
}

- (void)buildFloating {
    _floating = [UIButton buttonWithType:UIButtonTypeSystem];
    _floating.frame = CGRectMake(14, 90, 52, 52);
    _floating.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.55];
    _floating.layer.cornerRadius = 26;
    _floating.layer.borderWidth = 1;
    _floating.layer.borderColor = [UIColor colorWithRed:0.2 green:1 blue:0.55 alpha:0.9].CGColor;
    [_floating setTitle:@"OX" forState:UIControlStateNormal];
    [_floating setTitleColor:[UIColor colorWithRed:0.2 green:1 blue:0.55 alpha:1] forState:UIControlStateNormal];
    _floating.titleLabel.font = [UIFont boldSystemFontOfSize:15];
    [_floating addTarget:self action:@selector(toggleCollapse) forControlEvents:UIControlEventTouchUpInside];
    [self addSubview:_floating];
}

- (void)toggleCollapse {
    _collapsed = !_collapsed;
    _panel.hidden = _collapsed;
}

- (UIView *)rowSwitch:(NSString *)title key:(int)key {
    UIView *row = [UIView new];
    row.translatesAutoresizingMaskIntoConstraints = NO;
    UILabel *l = lbl(title, 13, [UIColor whiteColor]);
    l.translatesAutoresizingMaskIntoConstraints = NO;
    UISwitch *sw = [UISwitch new];
    sw.translatesAutoresizingMaskIntoConstraints = NO;
    sw.transform = CGAffineTransformMakeScale(0.78, 0.78);
    sw.onTintColor = [UIColor colorWithRed:0.16 green:0.85 blue:0.45 alpha:1];
    sw.tag = key;
    BOOL on = NO;
    switch (key) {
        case 1: on = gCfg.espOn; break;
        case 2: on = gCfg.espBox; break;
        case 3: on = gCfg.espName; break;
        case 4: on = gCfg.espDist; break;
        case 5: on = gCfg.espLine; break;
        case 6: on = gCfg.espHealth; break;
        case 7: on = gCfg.aimOn; break;
        case 8: on = gCfg.freeCam; break;
        case 9: on = gCfg.speedOn; break;
    }
    sw.on = on;
    [sw addTarget:self action:@selector(onSwitch:) forControlEvents:UIControlEventValueChanged];
    [row addSubview:l];
    [row addSubview:sw];
    [NSLayoutConstraint activateConstraints:@[
        [l.leadingAnchor constraintEqualToAnchor:row.leadingAnchor constant:10],
        [l.centerYAnchor constraintEqualToAnchor:row.centerYAnchor],
        [sw.trailingAnchor constraintEqualToAnchor:row.trailingAnchor constant:-8],
        [sw.centerYAnchor constraintEqualToAnchor:row.centerYAnchor],
        [row.heightAnchor constraintEqualToConstant:34]
    ]];
    return row;
}

- (UIView *)rowSlider:(NSString *)title key:(int)key min:(float)mn max:(float)mx val:(float)v {
    UIView *row = [UIView new];
    row.translatesAutoresizingMaskIntoConstraints = NO;
    UILabel *l = lbl(title, 12, [UIColor whiteColor]);
    l.translatesAutoresizingMaskIntoConstraints = NO;
    UILabel *val = lbl([NSString stringWithFormat:@"%.0f", v], 12, [UIColor colorWithRed:0.2 green:1 blue:0.55 alpha:1]);
    val.translatesAutoresizingMaskIntoConstraints = NO;
    val.tag = 900 + key;
    UISlider *s = [UISlider new];
    s.translatesAutoresizingMaskIntoConstraints = NO;
    s.minimumValue = mn;
    s.maximumValue = mx;
    s.value = v;
    s.tag = key;
    s.minimumTrackTintColor = [UIColor colorWithRed:0.16 green:0.85 blue:0.45 alpha:1];
    [s addTarget:self action:@selector(onSlider:) forControlEvents:UIControlEventValueChanged];
    [row addSubview:l];
    [row addSubview:val];
    [row addSubview:s];
    [NSLayoutConstraint activateConstraints:@[
        [l.leadingAnchor constraintEqualToAnchor:row.leadingAnchor constant:10],
        [l.topAnchor constraintEqualToAnchor:row.topAnchor constant:2],
        [val.trailingAnchor constraintEqualToAnchor:row.trailingAnchor constant:-10],
        [val.centerYAnchor constraintEqualToAnchor:l.centerYAnchor],
        [s.leadingAnchor constraintEqualToAnchor:row.leadingAnchor constant:10],
        [s.trailingAnchor constraintEqualToAnchor:row.trailingAnchor constant:-10],
        [s.topAnchor constraintEqualToAnchor:l.bottomAnchor constant:0],
        [row.heightAnchor constraintEqualToConstant:44]
    ]];
    return row;
}

- (void)buildPanel {
    CGFloat w = 246;
    _panel = [[UIView alloc] initWithFrame:CGRectMake(14, 150, w, 470)];
    _panel.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.72];
    _panel.layer.cornerRadius = 14;
    _panel.layer.borderWidth = 1;
    _panel.layer.borderColor = [[UIColor colorWithRed:0.2 green:1 blue:0.55 alpha:0.5] CGColor];
    _panel.clipsToBounds = YES;
    [self addSubview:_panel];

    UILabel *hdr = lbl(@"  OXIDE  •  iOS", 15, [UIColor colorWithRed:0.2 green:1 blue:0.55 alpha:1]);
    hdr.frame = CGRectMake(0, 0, w, 38);
    hdr.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.06];
    [_panel addSubview:hdr];

    UIButton *close = [UIButton buttonWithType:UIButtonTypeSystem];
    close.frame = CGRectMake(w - 34, 4, 30, 30);
    [close setTitle:@"×" forState:UIControlStateNormal];
    close.titleLabel.font = [UIFont systemFontOfSize:22];
    [close setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [close addTarget:self action:@selector(toggleCollapse) forControlEvents:UIControlEventTouchUpInside];
    [_panel addSubview:close];

    UIScrollView *sv = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 38, w, 470 - 38)];
    [_panel addSubview:sv];
    _stack = [[UIStackView alloc] initWithFrame:CGRectMake(0, 0, w, 10)];
    _stack.axis = UILayoutConstraintAxisVertical;
    _stack.spacing = 2;
    _stack.translatesAutoresizingMaskIntoConstraints = NO;
    [sv addSubview:_stack];
    [NSLayoutConstraint activateConstraints:@[
        [_stack.leadingAnchor constraintEqualToAnchor:sv.leadingAnchor],
        [_stack.trailingAnchor constraintEqualToAnchor:sv.trailingAnchor],
        [_stack.topAnchor constraintEqualToAnchor:sv.topAnchor constant:4],
        [_stack.bottomAnchor constraintEqualToAnchor:sv.bottomAnchor constant:-8],
        [_stack.widthAnchor constraintEqualToAnchor:sv.widthAnchor]
    ]];

    [_stack addArrangedSubview:[self rowSwitch:@"تشغيل ESP" key:1]];
    [_stack addArrangedSubview:[self rowSwitch:@"صندوق" key:2]];
    [_stack addArrangedSubview:[self rowSwitch:@"اسم اللاعب" key:3]];
    [_stack addArrangedSubview:[self rowSwitch:@"المسافة" key:4]];
    [_stack addArrangedSubview:[self rowSwitch:@"خط" key:5]];
    [_stack addArrangedSubview:[self rowSwitch:@"شريط الدم" key:6]];
    [_stack addArrangedSubview:[self rowSlider:@"أقصى مسافة (m)" key:11 min:10 max:800 val:gCfg.espMaxDist]];
    [_stack addArrangedSubview:[self rowSwitch:@"Aimbot" key:7]];
    [_stack addArrangedSubview:[self rowSlider:@"دائرة التصويب" key:12 min:10 max:400 val:gCfg.aimFov]];
    [_stack addArrangedSubview:[self rowSlider:@"نعومة التصويب" key:13 min:1 max:20 val:gCfg.aimSmooth]];
    [_stack addArrangedSubview:[self rowSwitch:@"كاميرا حرة" key:8]];
    [_stack addArrangedSubview:[self rowSlider:@"سرعة الكاميرا" key:14 min:1 max:40 val:gCfg.freeCamSpeed]];
    [_stack addArrangedSubview:[self rowSwitch:@"تسريع الحركة" key:9]];
    [_stack addArrangedSubview:[self rowSlider:@"مضاعف السرعة" key:15 min:1 max:10 val:gCfg.speedMul]];

    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(onDrag:)];
    [hdr addGestureRecognizer:pan];
    hdr.userInteractionEnabled = YES;
}

- (void)onDrag:(UIPanGestureRecognizer *)g {
    CGPoint t = [g translationInView:self];
    CGPoint c = _panel.center;
    _panel.center = CGPointMake(c.x + t.x, c.y + t.y);
    [g setTranslation:CGPointZero inView:self];
}

- (void)onSwitch:(UISwitch *)sw {
    switch (sw.tag) {
        case 1: gCfg.espOn = sw.on; break;
        case 2: gCfg.espBox = sw.on; break;
        case 3: gCfg.espName = sw.on; break;
        case 4: gCfg.espDist = sw.on; break;
        case 5: gCfg.espLine = sw.on; break;
        case 6: gCfg.espHealth = sw.on; break;
        case 7: gCfg.aimOn = sw.on; break;
        case 8: gCfg.freeCam = sw.on; break;
        case 9: gCfg.speedOn = sw.on; break;
    }
    cfgSave();
}

- (void)onSlider:(UISlider *)s {
    UILabel *v = (UILabel *)[_panel viewWithTag:900 + s.tag];
    if (v) v.text = [NSString stringWithFormat:@"%.0f", s.value];
    switch (s.tag) {
        case 11: gCfg.espMaxDist = s.value; break;
        case 12: gCfg.aimFov = s.value; break;
        case 13: gCfg.aimSmooth = s.value; break;
        case 14: gCfg.freeCamSpeed = s.value; break;
        case 15: gCfg.speedMul = s.value; break;
    }
    cfgSave();
}
@end

UIView *OxideMenu_create(void) {
    UIWindow *w = Oxide_overlayWindow();
    CGRect b = w ? w.bounds : [UIScreen mainScreen].bounds;
    return [[OxideMenu alloc] initWithFrame:b];
}
