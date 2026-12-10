#pragma once
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

UIColor *ColorFromHex420(NSString *hex, UIColor *fallback);
UIWindow * _Nullable ActiveKeyWindow420(void);
UIViewController * _Nullable TopViewController420(void);

@interface LiquidGlassView420 : UIView
@property (nonatomic, readonly) UIView *contentContainer;
@property (nonatomic, strong, nullable) UIColor *tintAccentColor;
- (void)applyCurrentStyle;
@end

@interface MeshBackdropView420 : UIView
- (void)updateWithArtwork:(UIImage * _Nullable)artwork;
- (void)startAnimation;
- (void)stopAnimation;
@end

@interface AppleMusicShell420 : NSObject
+ (instancetype)shared;
- (void)installUIHooks;
- (void)attachFloatingPillToKeyWindow;
- (void)presentLyrics;
- (void)presentSettings;
- (void)refreshAppearance;
@end

NS_ASSUME_NONNULL_END
