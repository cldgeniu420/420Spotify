#pragma once
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

extern NSNotificationName const kConfigDidChangeNotification420;

typedef NS_ENUM(NSInteger, FeatureType420) {
    FeatureTypeBool = 0,
    FeatureTypeFloat,
    FeatureTypeString
};

@interface FeatureDescriptor420 : NSObject
@property (nonatomic, copy) NSString *key;
@property (nonatomic, copy) NSString *category;
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *subtitle;
@property (nonatomic, assign) FeatureType420 type;
@property (nonatomic, assign) float minValue;
@property (nonatomic, assign) float maxValue;
@end

@interface Config420 : NSObject

+ (instancetype)shared;

// Premium & Network
@property (nonatomic, assign) BOOL adBlockEnabled;
@property (nonatomic, assign) BOOL blockAudioAds;
@property (nonatomic, assign) BOOL blockBannerAds;
@property (nonatomic, assign) BOOL blockVideoAds;
@property (nonatomic, assign) BOOL blockTelemetry;
@property (nonatomic, assign) BOOL blockUpsells;
@property (nonatomic, assign) BOOL enableCosmosJSONPatch;
@property (nonatomic, assign) BOOL spoofPremiumJSONFlags;
@property (nonatomic, assign) BOOL patchUnlimitedSkipsJSON;
@property (nonatomic, assign) BOOL patchOnDemandJSON;
@property (nonatomic, assign) BOOL disableForcedShuffleJSON;
@property (nonatomic, assign) BOOL hidePodcastsSection;
@property (nonatomic, assign) BOOL hideMerchAndEvents;
@property (nonatomic, assign) BOOL hideCanvasVideos;

// Lyrics & API Key
@property (nonatomic, assign) BOOL lyricsEnabled;
@property (nonatomic, assign) BOOL lyricsUseCustomAPI;
@property (nonatomic, copy)   NSString *lyricsApiBaseURL;
@property (nonatomic, copy)   NSString *lyricsApiKey;
@property (nonatomic, copy)   NSString *lyricsApiKeyHeader;
@property (nonatomic, assign) BOOL lyricsFallbackLRCLIB;
@property (nonatomic, assign) BOOL lyricsShowFloatingBar;
@property (nonatomic, assign) BOOL lyricsBlurInactiveLines;
@property (nonatomic, assign) BOOL lyricsDynamicMeshBG;
@property (nonatomic, assign) float lyricsFontSize;
@property (nonatomic, assign) float lyricsTimeOffsetMs;
@property (nonatomic, assign) BOOL lyricsAutoScroll;
@property (nonatomic, assign) BOOL lyricsKeepScreenAwake;

// Apple Music UI & Liquid Glass
@property (nonatomic, assign) BOOL appleMusicUIEnabled;
@property (nonatomic, assign) BOOL liquidGlassEnabled;
@property (nonatomic, assign) BOOL floatingGlassTabBar;
@property (nonatomic, copy)   NSString *appleMusicAccentHex;
@property (nonatomic, assign) float glassOpacity;
@property (nonatomic, assign) float glassCornerRadius;
@property (nonatomic, assign) BOOL glassSpecularRim;
@property (nonatomic, assign) BOOL glassDynamicArtworkTint;
@property (nonatomic, assign) BOOL hidePremiumTab;
@property (nonatomic, assign) BOOL hideCreateTab;
@property (nonatomic, assign) BOOL roundedArtworkStyle;
@property (nonatomic, assign) BOOL showFloatingQuickPill;

// Controls & Diagnostics
@property (nonatomic, assign) BOOL gestureThreeFingerTap;
@property (nonatomic, assign) BOOL gestureLongPressTabBar;
@property (nonatomic, assign) BOOL hapticFeedbackEnabled;
@property (nonatomic, assign) BOOL debugLoggingEnabled;

- (NSArray<FeatureDescriptor420 *> *)allFeatureDescriptors;
- (BOOL)boolForKey:(NSString *)key;
- (void)setBool:(BOOL)value forKey:(NSString *)key;
- (float)floatForKey:(NSString *)key;
- (void)setFloat:(float)value forKey:(NSString *)key;
- (NSString *)stringForKey:(NSString *)key;
- (void)setString:(NSString *)value forKey:(NSString *)key;

- (NSString *)exportJSON;
- (BOOL)importJSON:(NSString *)jsonString error:(NSError * _Nullable * _Nullable)error;
- (void)resetDefaults;

@end

NS_ASSUME_NONNULL_END
