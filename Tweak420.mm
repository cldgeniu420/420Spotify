#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "Config420.h"
#import "Swizzle420.h"
#import "TargetResolver420.h"
#import "LiquidGlass420.h"

@interface GestureHost420 : NSObject
+ (instancetype)shared;
- (void)attachToKeyWindow;
@end

@implementation GestureHost420

+ (instancetype)shared {
    static GestureHost420 *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[GestureHost420 alloc] init];
    });
    return instance;
}

- (void)attachToKeyWindow {
    UIWindow *win = ActiveKeyWindow420();
    if (!win) return;

    for (UIGestureRecognizer *gr in win.gestureRecognizers) {
        if ([gr.name isEqualToString:@"420ThreeFingerTap"]) return;
    }

    UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(handleThreeFingerTap)];
    tap.name = @"420ThreeFingerTap";
    tap.numberOfTouchesRequired = 3;
    tap.numberOfTapsRequired = 2;
    [win addGestureRecognizer:tap];
}

- (void)handleThreeFingerTap {
    if (!Config420.shared.gestureThreeFingerTap) return;
    [AppleMusicShell420.shared presentSettings];
}

@end

__attribute__((constructor))
static void InitTweak420(void) {
    @autoreleasepool {
        Log420(@"INIT", @"Loading 420.dylib...");
        [TargetResolver420.shared installNetworkHooks];
        [TargetResolver420.shared installNowPlayingHooks];
        [AppleMusicShell420.shared installUIHooks];

        [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification
                                                          object:nil
                                                           queue:[NSOperationQueue mainQueue]
                                                      usingBlock:^(NSNotification * _Nonnull note) {
            static dispatch_once_t probeOnce;
            dispatch_once(&probeOnce, ^{
                [TargetResolver420.shared probeSpotifyRuntime];
            });
            [AppleMusicShell420.shared attachFloatingPillToKeyWindow];
            [GestureHost420.shared attachToKeyWindow];
        }];
    }
}
