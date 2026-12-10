#import "Config420.h"

NSNotificationName const kConfigDidChangeNotification420 = @"com.420.config.changed";
static NSString * const kPrefix420 = @"com.tweak420.";

@implementation FeatureDescriptor420
@end

@interface Config420 ()
@property (nonatomic, strong) NSDictionary<NSString *, id> *defaultsMap;
@property (nonatomic, strong) NSArray<FeatureDescriptor420 *> *descriptors;
@end

@implementation Config420

+ (instancetype)shared {
    static Config420 *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[Config420 alloc] init];
    });
    return instance;
}

- (instancetype)init {
    if ((self = [super init])) {
        _defaultsMap = @{
            // Premium & Network
            @"adBlockEnabled": @YES,
            @"blockAudioAds": @YES,
            @"blockBannerAds": @YES,
            @"blockVideoAds": @YES,
            @"blockTelemetry": @YES,
            @"blockUpsells": @YES,
            @"enableCosmosJSONPatch": @YES,
            @"spoofPremiumJSONFlags": @YES,
            @"patchUnlimitedSkipsJSON": @YES,
            @"patchOnDemandJSON": @YES,
            @"disableForcedShuffleJSON": @YES,
            @"hidePodcastsSection": @NO,
            @"hideMerchAndEvents": @YES,
            @"hideCanvasVideos": @NO,

            // Lyrics & API Key
            @"lyricsEnabled": @YES,
            @"lyricsUseCustomAPI": @NO,
            @"lyricsApiBaseURL": @"https://your-lyrics-api.example.com/v1/lyrics",
            @"lyricsApiKey": @"",
            @"lyricsApiKeyHeader": @"Authorization",
            @"lyricsFallbackLRCLIB": @YES,
            @"lyricsShowFloatingBar": @YES,
            @"lyricsBlurInactiveLines": @YES,
            @"lyricsDynamicMeshBG": @YES,
            @"lyricsFontSize": @26.0f,
            @"lyricsTimeOffsetMs": @0.0f,
            @"lyricsAutoScroll": @YES,
            @"lyricsKeepScreenAwake": @YES,

            // Apple Music UI & Liquid Glass
            @"appleMusicUIEnabled": @YES,
            @"liquidGlassEnabled": @YES,
            @"floatingGlassTabBar": @YES,
            @"appleMusicAccentHex": @"#FA243C",
            @"glassOpacity": @0.82f,
            @"glassCornerRadius": @26.0f,
            @"glassSpecularRim": @YES,
            @"glassDynamicArtworkTint": @YES,
            @"hidePremiumTab": @YES,
            @"hideCreateTab": @NO,
            @"roundedArtworkStyle": @YES,
            @"showFloatingQuickPill": @YES,

            // Controls & Diagnostics
            @"gestureThreeFingerTap": @YES,
            @"gestureLongPressTabBar": @YES,
            @"hapticFeedbackEnabled": @YES,
            @"debugLoggingEnabled": @NO,
        };
        [self buildDescriptors];
    }
    return self;
}

static FeatureDescriptor420 *MakeBoolDesc(NSString *cat, NSString *key, NSString *title, NSString *sub) {
    FeatureDescriptor420 *d = [FeatureDescriptor420 new];
    d.category = cat; d.key = key; d.title = title; d.subtitle = sub; d.type = FeatureTypeBool;
    return d;
}

static FeatureDescriptor420 *MakeFloatDesc(NSString *cat, NSString *key, NSString *title, NSString *sub, float minV, float maxV) {
    FeatureDescriptor420 *d = [FeatureDescriptor420 new];
    d.category = cat; d.key = key; d.title = title; d.subtitle = sub;
    d.type = FeatureTypeFloat; d.minValue = minV; d.maxValue = maxV;
    return d;
}

static FeatureDescriptor420 *MakeStrDesc(NSString *cat, NSString *key, NSString *title, NSString *sub) {
    FeatureDescriptor420 *d = [FeatureDescriptor420 new];
    d.category = cat; d.key = key; d.title = title; d.subtitle = sub; d.type = FeatureTypeString;
    return d;
}

- (void)buildDescriptors {
    NSString *cNet = @"Premium & Network";
    NSString *cLyr = @"Lyrics & API Key";
    NSString *cUI  = @"Apple Music UI & Liquid Glass";
    NSString *cCtl = @"Controls & Diagnostics";

    self.descriptors = @[
        MakeBoolDesc(cNet, @"adBlockEnabled", @"Master Ad-Blocker", @"Intercept ad endpoints in NSURLSession"),
        MakeBoolDesc(cNet, @"blockAudioAds", @"Block Audio Ads", @"Drop audio ad slots and ad-logic payloads"),
        MakeBoolDesc(cNet, @"blockBannerAds", @"Block Banner & Home Ads", @"Drop display ad requests"),
        MakeBoolDesc(cNet, @"blockVideoAds", @"Block Video Ads", @"Block video ad streams and manifests"),
        MakeBoolDesc(cNet, @"blockTelemetry", @"Block Ad Telemetry", @"Block tracking beacons and gabo receiver"),
        MakeBoolDesc(cNet, @"blockUpsells", @"Hide Premium Upsells", @"Strip upsell cards from JSON responses"),
        MakeBoolDesc(cNet, @"enableCosmosJSONPatch", @"JSON ProductState Patcher", @"Rewrite JSON capability flags when exposed"),
        MakeBoolDesc(cNet, @"spoofPremiumJSONFlags", @"Spoof Premium Attributes", @"Set catalogue/type to premium in JSON"),
        MakeBoolDesc(cNet, @"patchUnlimitedSkipsJSON", @"Patch Unlimited Skips Flag", @"Set skip restriction flags to unlimited"),
        MakeBoolDesc(cNet, @"patchOnDemandJSON", @"Patch On-Demand Flag", @"Enable on-demand playback flags in JSON"),
        MakeBoolDesc(cNet, @"disableForcedShuffleJSON", @"Disable Forced Shuffle Flag", @"Clear shuffle-restricted JSON attribute"),
        MakeBoolDesc(cNet, @"hidePodcastsSection", @"Filter Podcast Feed Cards", @"Remove podcast promos from JSON responses"),
        MakeBoolDesc(cNet, @"hideMerchAndEvents", @"Hide Merch & Live Events", @"Drop merch/concert endpoints"),
        MakeBoolDesc(cNet, @"hideCanvasVideos", @"Block Canvas Looping Videos", @"Save data by blocking canvas endpoints"),

        MakeBoolDesc(cLyr, @"lyricsEnabled", @"Enable 420 Synced Lyrics", @"Built-in synced lyrics engine"),
        MakeBoolDesc(cLyr, @"lyricsUseCustomAPI", @"Use Custom API Key Provider", @"Query your own lyrics API using key below"),
        MakeStrDesc(cLyr, @"lyricsApiBaseURL", @"Custom Lyrics API URL", @"Endpoint accepting ?artist=&track=&album=&duration="),
        MakeStrDesc(cLyr, @"lyricsApiKey", @"Custom API Key", @"Sent via Authorization Bearer or custom header"),
        MakeStrDesc(cLyr, @"lyricsApiKeyHeader", @"API Key Header Name", @"Authorization (adds Bearer) or X-API-Key"),
        MakeBoolDesc(cLyr, @"lyricsFallbackLRCLIB", @"Fallback to LRCLIB", @"Use LRCLIB if custom key is empty or misses"),
        MakeBoolDesc(cLyr, @"lyricsShowFloatingBar", @"Live Floating Lyric Bar", @"Show active synced lyric in Liquid Glass pill"),
        MakeBoolDesc(cLyr, @"lyricsBlurInactiveLines", @"Apple Music Line Focus", @"Dim and scale inactive lines smoothly"),
        MakeBoolDesc(cLyr, @"lyricsDynamicMeshBG", @"Artwork Mesh Background", @"Animated color backdrop from album art"),
        MakeFloatDesc(cLyr, @"lyricsFontSize", @"Lyrics Font Size", @"Point size for fullscreen lyrics", 18.0f, 38.0f),
        MakeFloatDesc(cLyr, @"lyricsTimeOffsetMs", @"Sync Offset (ms)", @"Shift lyrics earlier/later in milliseconds", -2000.0f, 2000.0f),
        MakeBoolDesc(cLyr, @"lyricsAutoScroll", @"Auto-Follow Track", @"Automatically scroll to active line"),
        MakeBoolDesc(cLyr, @"lyricsKeepScreenAwake", @"Keep Screen Awake", @"Disable auto-lock while lyrics sheet is open"),

        MakeBoolDesc(cUI, @"appleMusicUIEnabled", @"Apple Music UI Redesign", @"Apply Apple Music palette and layout"),
        MakeBoolDesc(cUI, @"liquidGlassEnabled", @"Liquid Glass Engine", @"Translucent glass + specular rim lighting"),
        MakeBoolDesc(cUI, @"floatingGlassTabBar", @"Floating Glass Tab Bar", @"Capsule-style Liquid Glass bottom navigation"),
        MakeStrDesc(cUI, @"appleMusicAccentHex", @"Accent Hex Color", @"Default Apple Music Pink: #FA243C"),
        MakeFloatDesc(cUI, @"glassOpacity", @"Glass Opacity", @"Material translucency intensity", 0.35f, 1.0f),
        MakeFloatDesc(cUI, @"glassCornerRadius", @"Glass Corner Radius", @"Capsule and sheet corner radius", 10.0f, 34.0f),
        MakeBoolDesc(cUI, @"glassSpecularRim", @"Specular Glass Rim", @"Render directional refracted edge highlight"),
        MakeBoolDesc(cUI, @"glassDynamicArtworkTint", @"Dynamic Artwork Tint", @"Tint Liquid Glass from current album cover"),
        MakeBoolDesc(cUI, @"hidePremiumTab", @"Hide Premium Tab", @"Remove Premium item from bottom tab bar"),
        MakeBoolDesc(cUI, @"hideCreateTab", @"Hide Create (+) Tab", @"Remove Create item from bottom tab bar"),
        MakeBoolDesc(cUI, @"roundedArtworkStyle", @"Apple Music Artwork Shadow", @"Continuous squircle corners on covers"),
        MakeBoolDesc(cUI, @"showFloatingQuickPill", @"Floating 420 Pill", @"Quick Liquid Glass pill for Lyrics & Settings"),

        MakeBoolDesc(cCtl, @"gestureThreeFingerTap", @"3-Finger Double Tap", @"Open 420 Settings from anywhere"),
        MakeBoolDesc(cCtl, @"gestureLongPressTabBar", @"Long-Press Tab Bar", @"Hold tab bar 0.6s to open 420 Settings"),
        MakeBoolDesc(cCtl, @"hapticFeedbackEnabled", @"Haptic Feedback", @"Tactile response on buttons and lyrics"),
        MakeBoolDesc(cCtl, @"debugLoggingEnabled", @"Verbose Runtime Logs", @"Record intercepted requests and hook probes"),
    ];
}

- (NSArray<FeatureDescriptor420 *> *)allFeatureDescriptors {
    return self.descriptors;
}

- (NSString *)prefKey:(NSString *)key {
    return [kPrefix420 stringByAppendingString:key];
}

- (BOOL)boolForKey:(NSString *)key {
    id val = [[NSUserDefaults standardUserDefaults] objectForKey:[self prefKey:key]];
    if ([val isKindOfClass:[NSNumber class]]) return [val boolValue];
    id def = self.defaultsMap[key];
    return [def isKindOfClass:[NSNumber class]] ? [def boolValue] : NO;
}

- (void)setBool:(BOOL)value forKey:(NSString *)key {
    [[NSUserDefaults standardUserDefaults] setBool:value forKey:[self prefKey:key]];
    [[NSNotificationCenter defaultCenter] postNotificationName:kConfigDidChangeNotification420 object:key];
}

- (float)floatForKey:(NSString *)key {
    id val = [[NSUserDefaults standardUserDefaults] objectForKey:[self prefKey:key]];
    if ([val isKindOfClass:[NSNumber class]]) return [val floatValue];
    id def = self.defaultsMap[key];
    return [def isKindOfClass:[NSNumber class]] ? [def floatValue] : 0.0f;
}

- (void)setFloat:(float)value forKey:(NSString *)key {
    [[NSUserDefaults standardUserDefaults] setFloat:value forKey:[self prefKey:key]];
    [[NSNotificationCenter defaultCenter] postNotificationName:kConfigDidChangeNotification420 object:key];
}

- (NSString *)stringForKey:(NSString *)key {
    id val = [[NSUserDefaults standardUserDefaults] objectForKey:[self prefKey:key]];
    if ([val isKindOfClass:[NSString class]]) return val;
    id def = self.defaultsMap[key];
    return [def isKindOfClass:[NSString class]] ? def : @"";
}

- (void)setString:(NSString *)value forKey:(NSString *)key {
    [[NSUserDefaults standardUserDefaults] setObject:(value ?: @"") forKey:[self prefKey:key]];
    [[NSNotificationCenter defaultCenter] postNotificationName:kConfigDidChangeNotification420 object:key];
}

- (NSString *)exportJSON {
    NSMutableDictionary *dict = [NSMutableDictionary dictionary];
    for (FeatureDescriptor420 *d in self.descriptors) {
        if (d.type == FeatureTypeBool) dict[d.key] = @([self boolForKey:d.key]);
        else if (d.type == FeatureTypeFloat) dict[d.key] = @([self floatForKey:d.key]);
        else dict[d.key] = [self stringForKey:d.key];
    }
    NSData *data = [NSJSONSerialization dataWithJSONObject:dict options:NSJSONWritingPrettyPrinted error:nil];
    return data ? [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] : @"{}";
}

- (BOOL)importJSON:(NSString *)jsonString error:(NSError **)error {
    NSData *data = [jsonString dataUsingEncoding:NSUTF8StringEncoding];
    if (!data) return NO;
    id parsed = [NSJSONSerialization JSONObjectWithData:data options:0 error:error];
    if (![parsed isKindOfClass:[NSDictionary class]]) return NO;
    NSDictionary *dict = (NSDictionary *)parsed;
    for (FeatureDescriptor420 *d in self.descriptors) {
        id v = dict[d.key];
        if (!v) continue;
        if (d.type == FeatureTypeBool && [v isKindOfClass:[NSNumber class]]) [self setBool:[v boolValue] forKey:d.key];
        else if (d.type == FeatureTypeFloat && [v isKindOfClass:[NSNumber class]]) [self setFloat:[v floatValue] forKey:d.key];
        else if (d.type == FeatureTypeString && [v isKindOfClass:[NSString class]]) [self setString:v forKey:d.key];
    }
    return YES;
}

- (void)resetDefaults {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    for (NSString *k in self.defaultsMap.allKeys) {
        [ud removeObjectForKey:[self prefKey:k]];
    }
    [[NSNotificationCenter defaultCenter] postNotificationName:kConfigDidChangeNotification420 object:nil];
}

#define BOOL_PROP(name, setter) \
- (BOOL)name { return [self boolForKey:@#name]; } \
- (void)setter:(BOOL)v { [self setBool:v forKey:@#name]; }

#define FLOAT_PROP(name, setter) \
- (float)name { return [self floatForKey:@#name]; } \
- (void)setter:(float)v { [self setFloat:v forKey:@#name]; }

#define STR_PROP(name, setter) \
- (NSString *)name { return [self stringForKey:@#name]; } \
- (void)setter:(NSString *)v { [self setString:v forKey:@#name]; }

BOOL_PROP(adBlockEnabled, setAdBlockEnabled)
BOOL_PROP(blockAudioAds, setBlockAudioAds)
BOOL_PROP(blockBannerAds, setBlockBannerAds)
BOOL_PROP(blockVideoAds, setBlockVideoAds)
BOOL_PROP(blockTelemetry, setBlockTelemetry)
BOOL_PROP(blockUpsells, setBlockUpsells)
BOOL_PROP(enableCosmosJSONPatch, setEnableCosmosJSONPatch)
BOOL_PROP(spoofPremiumJSONFlags, setSpoofPremiumJSONFlags)
BOOL_PROP(patchUnlimitedSkipsJSON, setPatchUnlimitedSkipsJSON)
BOOL_PROP(patchOnDemandJSON, setPatchOnDemandJSON)
BOOL_PROP(disableForcedShuffleJSON, setDisableForcedShuffleJSON)
BOOL_PROP(hidePodcastsSection, setHidePodcastsSection)
BOOL_PROP(hideMerchAndEvents, setHideMerchAndEvents)
BOOL_PROP(hideCanvasVideos, setHideCanvasVideos)

BOOL_PROP(lyricsEnabled, setLyricsEnabled)
BOOL_PROP(lyricsUseCustomAPI, setLyricsUseCustomAPI)
STR_PROP(lyricsApiBaseURL, setLyricsApiBaseURL)
STR_PROP(lyricsApiKey, setLyricsApiKey)
STR_PROP(lyricsApiKeyHeader, setLyricsApiKeyHeader)
BOOL_PROP(lyricsFallbackLRCLIB, setLyricsFallbackLRCLIB)
BOOL_PROP(lyricsShowFloatingBar, setLyricsShowFloatingBar)
BOOL_PROP(lyricsBlurInactiveLines, setLyricsBlurInactiveLines)
BOOL_PROP(lyricsDynamicMeshBG, setLyricsDynamicMeshBG)
FLOAT_PROP(lyricsFontSize, setLyricsFontSize)
FLOAT_PROP(lyricsTimeOffsetMs, setLyricsTimeOffsetMs)
BOOL_PROP(lyricsAutoScroll, setLyricsAutoScroll)
BOOL_PROP(lyricsKeepScreenAwake, setLyricsKeepScreenAwake)

BOOL_PROP(appleMusicUIEnabled, setAppleMusicUIEnabled)
BOOL_PROP(liquidGlassEnabled, setLiquidGlassEnabled)
BOOL_PROP(floatingGlassTabBar, setFloatingGlassTabBar)
STR_PROP(appleMusicAccentHex, setAppleMusicAccentHex)
FLOAT_PROP(glassOpacity, setGlassOpacity)
FLOAT_PROP(glassCornerRadius, setGlassCornerRadius)
BOOL_PROP(glassSpecularRim, setGlassSpecularRim)
BOOL_PROP(glassDynamicArtworkTint, setGlassDynamicArtworkTint)
BOOL_PROP(hidePremiumTab, setHidePremiumTab)
BOOL_PROP(hideCreateTab, setHideCreateTab)
BOOL_PROP(roundedArtworkStyle, setRoundedArtworkStyle)
BOOL_PROP(showFloatingQuickPill, setShowFloatingQuickPill)

BOOL_PROP(gestureThreeFingerTap, setGestureThreeFingerTap)
BOOL_PROP(gestureLongPressTabBar, setGestureLongPressTabBar)
BOOL_PROP(hapticFeedbackEnabled, setHapticFeedbackEnabled)
BOOL_PROP(debugLoggingEnabled, setDebugLoggingEnabled)

@end
