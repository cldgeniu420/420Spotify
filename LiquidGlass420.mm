#import "LiquidGlass420.h"
#import "Config420.h"
#import "Swizzle420.h"
#import "TargetResolver420.h"
#import "LyricsEngine420.h"
#import "SettingsUI420.h"
#import <CoreImage/CoreImage.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>

UIColor *ColorFromHex420(NSString *hex, UIColor *fallback) {
    NSString *clean = [[hex stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]]
                       stringByReplacingOccurrencesOfString:@"#" withString:@""];
    if (clean.length != 6) return fallback;
    unsigned int rgb = 0;
    NSScanner *scanner = [NSScanner scannerWithString:clean];
    if (![scanner scanHexInt:&rgb]) return fallback;
    return [UIColor colorWithRed:((rgb >> 16) & 0xFF) / 255.0
                           green:((rgb >> 8) & 0xFF) / 255.0
                            blue:(rgb & 0xFF) / 255.0
                           alpha:1.0];
}

UIWindow *ActiveKeyWindow420(void) {
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (scene.activationState == UISceneActivationStateForegroundActive &&
            [scene isKindOfClass:[UIWindowScene class]]) {
            UIWindowScene *ws = (UIWindowScene *)scene;
            for (UIWindow *w in ws.windows) {
                if (w.isKeyWindow) return w;
            }
            if (ws.windows.firstObject) return ws.windows.firstObject;
        }
    }
    return nil;
}

UIViewController *TopViewController420(void) {
    UIViewController *vc = ActiveKeyWindow420().rootViewController;
    while (vc.presentedViewController) {
        vc = vc.presentedViewController;
    }
    return vc;
}

static UIColor *DominantColorFromImage420(UIImage *image) {
    if (!image.CGImage) return [UIColor colorWithRed:0.18 green:0.12 blue:0.25 alpha:1.0];
    CIImage *ci = [CIImage imageWithCGImage:image.CGImage];
    CIVector *extent = [CIVector vectorWithCGRect:ci.extent];
    CIFilter *filter = [CIFilter filterWithName:@"CIAreaAverage"
                                  keysAndValues:kCIInputImageKey, ci, kCIInputExtentKey, extent, nil];
    CIImage *outImg = filter.outputImage;
    if (!outImg) return [UIColor colorWithRed:0.18 green:0.12 blue:0.25 alpha:1.0];

    uint8_t rgba[4] = {40, 30, 60, 255};
    CIContext *ctx = [CIContext contextWithOptions:@{kCIContextWorkingColorSpace: [NSNull null]}];
    [ctx render:outImg toBitmap:rgba rowBytes:4 bounds:CGRectMake(0, 0, 1, 1) format:kCIFormatRGBA8 colorSpace:nil];
    return [UIColor colorWithRed:rgba[0] / 255.0 green:rgba[1] / 255.0 blue:rgba[2] / 255.0 alpha:1.0];
}

// MARK: - LiquidGlassView420

@interface LiquidGlassView420 ()
@property (nonatomic, strong) UIVisualEffectView *blurView;
@property (nonatomic, strong) UIView *tintLayerView;
@property (nonatomic, strong) CAGradientLayer *sheenLayer;
@property (nonatomic, strong) CAGradientLayer *specularBorderLayer;
@property (nonatomic, strong) CAShapeLayer *specularMaskLayer;
@property (nonatomic, strong) UIView *contentContainer;
@end

@implementation LiquidGlassView420

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.backgroundColor = [UIColor clearColor];
        self.layer.shadowColor = [UIColor blackColor].CGColor;
        self.layer.shadowOpacity = 0.35f;
        self.layer.shadowRadius = 18.0f;
        self.layer.shadowOffset = CGSizeMake(0, 8);

        UIBlurEffect *blur = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemUltraThinMaterialDark];
        _blurView = [[UIVisualEffectView alloc] initWithEffect:blur];
        _blurView.clipsToBounds = YES;
        _blurView.layer.cornerCurve = kCACornerCurveContinuous;
        [self addSubview:_blurView];

        _tintLayerView = [[UIView alloc] init];
        _tintLayerView.userInteractionEnabled = NO;
        [_blurView.contentView addSubview:_tintLayerView];

        _sheenLayer = [CAGradientLayer layer];
        _sheenLayer.colors = @[
            (id)[UIColor colorWithWhite:1.0 alpha:0.22].CGColor,
            (id)[UIColor colorWithWhite:1.0 alpha:0.04].CGColor,
            (id)[UIColor colorWithWhite:1.0 alpha:0.0].CGColor
        ];
        _sheenLayer.locations = @[@0.0, @0.35, @1.0];
        _sheenLayer.startPoint = CGPointMake(0.15, 0.0);
        _sheenLayer.endPoint = CGPointMake(0.85, 1.0);
        [_blurView.contentView.layer addSublayer:_sheenLayer];

        _specularBorderLayer = [CAGradientLayer layer];
        _specularBorderLayer.colors = @[
            (id)[UIColor colorWithWhite:1.0 alpha:0.55].CGColor,
            (id)[UIColor colorWithWhite:1.0 alpha:0.10].CGColor,
            (id)[UIColor colorWithWhite:1.0 alpha:0.35].CGColor
        ];
        _specularBorderLayer.startPoint = CGPointMake(0, 0);
        _specularBorderLayer.endPoint = CGPointMake(1, 1);

        _specularMaskLayer = [CAShapeLayer layer];
        _specularMaskLayer.fillColor = [UIColor clearColor].CGColor;
        _specularMaskLayer.strokeColor = [UIColor whiteColor].CGColor;
        _specularMaskLayer.lineWidth = 1.25;
        _specularBorderLayer.mask = _specularMaskLayer;
        [_blurView.contentView.layer addSublayer:_specularBorderLayer];

        _contentContainer = [[UIView alloc] init];
        _contentContainer.backgroundColor = [UIColor clearColor];
        [_blurView.contentView addSubview:_contentContainer];

        [self applyCurrentStyle];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat radius = MIN(Config420.shared.glassCornerRadius, MIN(self.bounds.size.width, self.bounds.size.height) * 0.5);
    self.blurView.frame = self.bounds;
    self.blurView.layer.cornerRadius = radius;
    self.tintLayerView.frame = self.bounds;
    self.contentContainer.frame = self.bounds;
    self.sheenLayer.frame = self.bounds;
    self.specularBorderLayer.frame = self.bounds;
    self.specularMaskLayer.path = [UIBezierPath bezierPathWithRoundedRect:CGRectInset(self.bounds, 0.6, 0.6)
                                                             cornerRadius:radius].CGPath;
    self.layer.shadowPath = [UIBezierPath bezierPathWithRoundedRect:self.bounds cornerRadius:radius].CGPath;
}

- (void)applyCurrentStyle {
    Config420 *cfg = Config420.shared;
    self.blurView.alpha = cfg.liquidGlassEnabled ? cfg.glassOpacity : 0.96f;
    self.specularBorderLayer.hidden = !(cfg.liquidGlassEnabled && cfg.glassSpecularRim);
    self.sheenLayer.hidden = !cfg.liquidGlassEnabled;

    UIColor *tint = self.tintAccentColor ?: [UIColor colorWithWhite:1.0 alpha:0.06];
    self.tintLayerView.backgroundColor = [tint colorWithAlphaComponent:(cfg.liquidGlassEnabled ? 0.14 : 0.05)];
    [self setNeedsLayout];
}

@end

// MARK: - MeshBackdropView420

@interface MeshBackdropView420 ()
@property (nonatomic, strong) CAGradientLayer *grad1;
@property (nonatomic, strong) CAGradientLayer *grad2;
@end

@implementation MeshBackdropView420

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        self.backgroundColor = [UIColor colorWithRed:0.06 green:0.06 blue:0.08 alpha:1.0];
        _grad1 = [CAGradientLayer layer];
        _grad1.colors = @[
            (id)[UIColor colorWithRed:0.35 green:0.08 blue:0.18 alpha:0.9].CGColor,
            (id)[UIColor colorWithRed:0.06 green:0.06 blue:0.10 alpha:1.0].CGColor
        ];
        _grad1.startPoint = CGPointMake(0, 0);
        _grad1.endPoint = CGPointMake(1, 1);
        [self.layer addSublayer:_grad1];

        _grad2 = [CAGradientLayer layer];
        _grad2.type = kCAGradientLayerRadial;
        _grad2.colors = @[
            (id)[UIColor colorWithRed:0.98 green:0.14 blue:0.24 alpha:0.45].CGColor,
            (id)[UIColor clearColor].CGColor
        ];
        _grad2.startPoint = CGPointMake(0.8, 0.25);
        _grad2.endPoint = CGPointMake(0.1, 0.95);
        [self.layer addSublayer:_grad2];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    self.grad1.frame = self.bounds;
    self.grad2.frame = self.bounds;
}

- (void)updateWithArtwork:(UIImage *)artwork {
    UIColor *dom = DominantColorFromImage420(artwork);
    CGFloat h = 0, s = 0, b = 0, a = 0;
    [dom getHue:&h saturation:&s brightness:&b alpha:&a];
    UIColor *rich = [UIColor colorWithHue:h saturation:MIN(1.0, s + 0.25) brightness:MAX(0.28, MIN(0.55, b)) alpha:1.0];
    UIColor *shift = [UIColor colorWithHue:fmod(h + 0.12, 1.0) saturation:MIN(1.0, s + 0.3) brightness:0.45 alpha:0.55];

    self.grad1.colors = @[
        (id)rich.CGColor,
        (id)[UIColor colorWithRed:0.05 green:0.05 blue:0.07 alpha:1.0].CGColor
    ];
    self.grad2.colors = @[
        (id)shift.CGColor,
        (id)[UIColor clearColor].CGColor
    ];
}

- (void)startAnimation {
    CABasicAnimation *anim = [CABasicAnimation animationWithKeyPath:@"startPoint"];
    anim.fromValue = [NSValue valueWithCGPoint:CGPointMake(0.2, 0.15)];
    anim.toValue = [NSValue valueWithCGPoint:CGPointMake(0.85, 0.75)];
    anim.duration = 9.0;
    anim.autoreverses = YES;
    anim.repeatCount = HUGE_VALF;
    [self.grad2 addAnimation:anim forKey:@"meshDrift420"];
}

- (void)stopAnimation {
    [self.grad2 removeAnimationForKey:@"meshDrift420"];
}

@end

// MARK: - UITabBar Apple Music + Liquid Glass Hooks

static const NSInteger kGlassTabTag420 = 420001;
static const void *kLongPressKey420 = &kLongPressKey420;

@interface UITabBar (AppleMusic420)
- (void)s420_layoutSubviews;
- (void)s420_setItems:(NSArray<UITabBarItem *> *)items animated:(BOOL)animated;
@end

@implementation UITabBar (AppleMusic420)

- (void)s420_handleLongPress420:(UILongPressGestureRecognizer *)gr {
    if (gr.state == UIGestureRecognizerStateBegan && Config420.shared.gestureLongPressTabBar) {
        if (Config420.shared.hapticFeedbackEnabled) {
            [[[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleMedium] impactOccurred];
        }
        [AppleMusicShell420.shared presentSettings];
    }
}

- (void)s420_setItems:(NSArray<UITabBarItem *> *)items animated:(BOOL)animated {
    Config420 *cfg = Config420.shared;
    if ((cfg.hidePremiumTab || cfg.hideCreateTab) && items.count > 1) {
        NSMutableArray<UITabBarItem *> *filtered = [NSMutableArray array];
        for (UITabBarItem *it in items) {
            NSString *t = (it.title ?: @"").lowercaseString;
            NSString *acc = (it.accessibilityIdentifier ?: @"").lowercaseString;
            if (cfg.hidePremiumTab && ([t containsString:@"premium"] || [t containsString:@"премиум"] || [acc containsString:@"premium"])) {
                continue;
            }
            if (cfg.hideCreateTab && ([t isEqualToString:@"create"] || [t isEqualToString:@"создать"] || [acc containsString:@"create"])) {
                continue;
            }
            [filtered addObject:it];
        }
        [self s420_setItems:(filtered.count > 0 ? filtered : items) animated:animated];
        return;
    }
    [self s420_setItems:items animated:animated];
}

- (void)s420_layoutSubviews {
    [self s420_layoutSubviews];

    if (!objc_getAssociatedObject(self, kLongPressKey420)) {
        UILongPressGestureRecognizer *lp = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(s420_handleLongPress420:)];
        lp.minimumPressDuration = 0.6;
        [self addGestureRecognizer:lp];
        objc_setAssociatedObject(self, kLongPressKey420, lp, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }

    Config420 *cfg = Config420.shared;
    LiquidGlassView420 *glass = (LiquidGlassView420 *)[self viewWithTag:kGlassTabTag420];
    if (!(cfg.appleMusicUIEnabled && cfg.floatingGlassTabBar)) {
        glass.hidden = YES;
        return;
    }

    UIColor *accent = ColorFromHex420(cfg.appleMusicAccentHex, [UIColor systemPinkColor]);
    self.tintColor = accent;
    self.unselectedItemTintColor = [UIColor colorWithWhite:1.0 alpha:0.55];
    self.backgroundImage = [UIImage new];
    self.shadowImage = [UIImage new];
    self.backgroundColor = [UIColor clearColor];

    for (UIView *sub in self.subviews) {
        if ([NSStringFromClass([sub class]) containsString:@"BarBackground"]) {
            sub.hidden = YES;
        }
    }

    if (!glass) {
        glass = [[LiquidGlassView420 alloc] initWithFrame:CGRectZero];
        glass.tag = kGlassTabTag420;
        glass.userInteractionEnabled = NO;
        [self insertSubview:glass atIndex:0];
    }
    glass.hidden = NO;
    CGFloat bottomInset = self.safeAreaInsets.bottom;
    CGFloat h = MAX(52.0, self.bounds.size.height - bottomInset - 4.0);
    glass.frame = CGRectMake(14.0, 2.0, MAX(0, self.bounds.size.width - 28.0), h);
    [glass applyCurrentStyle];
}

@end

// MARK: - AppleMusicShell420 (Floating Liquid Glass Pill + Live Lyric Strip)

@interface AppleMusicShell420 ()
@property (nonatomic, strong, nullable) LiquidGlassView420 *floatingPill;
@property (nonatomic, strong, nullable) UILabel *pillLyricLabel;
@property (nonatomic, strong, nullable) CADisplayLink *pillSyncLink;
@property (nonatomic, strong, nullable) LyricsDocument420 *pillDoc;
@property (nonatomic, copy, nullable) NSString *pillTrackKey;
@end

@implementation AppleMusicShell420

+ (instancetype)shared {
    static AppleMusicShell420 *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[AppleMusicShell420 alloc] init];
    });
    return instance;
}

- (void)installUIHooks {
    SwizzleInstanceMethod420([UITabBar class], @selector(layoutSubviews), @selector(s420_layoutSubviews));
    SwizzleInstanceMethod420([UITabBar class], @selector(setItems:animated:), @selector(s420_setItems:animated:));

    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(handleTrackChanged:)
                                                 name:kTrackDidUpdateNotification420
                                               object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(refreshAppearance)
                                                 name:kConfigDidChangeNotification420
                                               object:nil];
}

- (void)attachFloatingPillToKeyWindow {
    UIWindow *win = ActiveKeyWindow420();
    if (!win) return;

    if (!self.floatingPill) {
        LiquidGlassView420 *pill = [[LiquidGlassView420 alloc] initWithFrame:CGRectMake(16, 108, win.bounds.size.width - 32, 42)];
        pill.autoresizingMask = UIViewAutoresizingFlexibleWidth;

        UIButton *lyricsBtn = [UIButton buttonWithType:UIButtonTypeSystem];
        lyricsBtn.frame = CGRectMake(8, 5, 32, 32);
        [lyricsBtn setImage:[UIImage systemImageNamed:@"quote.bubble.fill"] forState:UIControlStateNormal];
        lyricsBtn.tintColor = ColorFromHex420(Config420.shared.appleMusicAccentHex, [UIColor systemPinkColor]);
        [lyricsBtn addTarget:self action:@selector(presentLyrics) forControlEvents:UIControlEventTouchUpInside];

        UIButton *settingsBtn = [UIButton buttonWithType:UIButtonTypeSystem];
        settingsBtn.frame = CGRectMake(pill.bounds.size.width - 48, 5, 40, 32);
        settingsBtn.autoresizingMask = UIViewAutoresizingFlexibleLeftMargin;
        [settingsBtn setTitle:@"420" forState:UIControlStateNormal];
        settingsBtn.titleLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightHeavy];
        settingsBtn.tintColor = [UIColor whiteColor];
        [settingsBtn addTarget:self action:@selector(presentSettings) forControlEvents:UIControlEventTouchUpInside];

        UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(44, 4, pill.bounds.size.width - 96, 34)];
        lbl.autoresizingMask = UIViewAutoresizingFlexibleWidth;
        lbl.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
        lbl.textColor = [UIColor colorWithWhite:1.0 alpha:0.92];
        lbl.textAlignment = NSTextAlignmentCenter;
        lbl.text = @"420 • Liquid Glass Ready";
        lbl.userInteractionEnabled = YES;
        [lbl addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(presentLyrics)]];

        [pill.contentContainer addSubview:lyricsBtn];
        [pill.contentContainer addSubview:lbl];
        [pill.contentContainer addSubview:settingsBtn];

        UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(dragPill:)];
        [pill addGestureRecognizer:pan];

        self.floatingPill = pill;
        self.pillLyricLabel = lbl;
    }

    if (self.floatingPill.superview != win) {
        [win addSubview:self.floatingPill];
    }
    [self refreshAppearance];

    if (!self.pillSyncLink) {
        self.pillSyncLink = [CADisplayLink displayLinkWithTarget:self selector:@selector(tickFloatingLyric)];
        self.pillSyncLink.preferredFramesPerSecond = 15;
        [self.pillSyncLink addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
    }
}

- (void)dragPill:(UIPanGestureRecognizer *)pan {
    UIView *v = pan.view;
    UIView *parent = v.superview;
    if (!v || !parent) return;
    CGPoint t = [pan translationInView:parent];
    CGFloat ny = MAX(parent.safeAreaInsets.top + 8, MIN(parent.bounds.size.height - parent.safeAreaInsets.bottom - 52, v.center.y + t.y));
    v.center = CGPointMake(v.center.x, ny);
    [pan setTranslation:CGPointZero inView:parent];
}

- (void)handleTrackChanged:(NSNotification *)note {
    TrackState420 *track = [note.object isKindOfClass:[TrackState420 class]] ? note.object : TargetResolver420.shared.currentTrack;
    if (!track) return;

    if (Config420.shared.glassDynamicArtworkTint && track.artwork) {
        self.floatingPill.tintAccentColor = DominantColorFromImage420(track.artwork);
        [self.floatingPill applyCurrentStyle];
    }

    if (!Config420.shared.lyricsEnabled || !Config420.shared.lyricsShowFloatingBar) return;
    if ([self.pillTrackKey isEqualToString:track.trackKey]) return;

    self.pillTrackKey = track.trackKey;
    self.pillDoc = nil;
    self.pillLyricLabel.text = [NSString stringWithFormat:@"%@ — %@", track.title, track.artist];

    __weak typeof(self) weakSelf = self;
    [LyricsEngine420.shared fetchLyricsForTrack:track completion:^(LyricsDocument420 *doc, NSError *err) {
        if (!weakSelf || ![weakSelf.pillTrackKey isEqualToString:track.trackKey]) return;
        weakSelf.pillDoc = doc;
    }];
}

- (void)tickFloatingLyric {
    if (!Config420.shared.lyricsShowFloatingBar || !self.pillDoc || !self.pillDoc.synced) return;
    TrackState420 *track = TargetResolver420.shared.currentTrack;
    if (!track) return;
    NSInteger idx = [LyricsEngine420.shared activeLineIndexInDocument:self.pillDoc atTime:track.interpolatedPlaybackTime];
    if (idx >= 0 && idx < (NSInteger)self.pillDoc.lines.count) {
        NSString *txt = self.pillDoc.lines[idx].text;
        if (![self.pillLyricLabel.text isEqualToString:txt]) {
            self.pillLyricLabel.text = txt;
        }
    }
}

- (void)presentLyrics {
    UIViewController *top = TopViewController420();
    if (!top || [top isKindOfClass:[LyricsViewController420 class]]) return;
    LyricsViewController420 *vc = [[LyricsViewController420 alloc] init];
    vc.modalPresentationStyle = UIModalPresentationFullScreen;
    [top presentViewController:vc animated:YES completion:nil];
}

- (void)presentSettings {
    UIViewController *top = TopViewController420();
    if (!top) return;
    if ([top isKindOfClass:[UINavigationController class]]) {
        UINavigationController *nav = (UINavigationController *)top;
        if ([nav.topViewController isKindOfClass:[SettingsViewController420 class]]) return;
    }
    SettingsViewController420 *vc = [[SettingsViewController420 alloc] init];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:vc];
    nav.modalPresentationStyle = UIModalPresentationPageSheet;
    [top presentViewController:nav animated:YES completion:nil];
}

- (void)refreshAppearance {
    dispatch_async(dispatch_get_main_queue(), ^{
        self.floatingPill.hidden = !Config420.shared.showFloatingQuickPill;
        [self.floatingPill applyCurrentStyle];
    });
}

@end
