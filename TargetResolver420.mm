#import "TargetResolver420.h"
#import "Config420.h"
#import "Swizzle420.h"
#import <MediaPlayer/MediaPlayer.h>
#import <QuartzCore/QuartzCore.h>
#import <os/lock.h>

NSNotificationName const kTrackDidUpdateNotification420 = @"com.420.track.updated";

@implementation HookRecord420
@end

@implementation TrackState420

- (id)copyWithZone:(NSZone *)zone {
    TrackState420 *c = [[TrackState420 allocWithZone:zone] init];
    c.title = self.title;
    c.artist = self.artist;
    c.album = self.album;
    c.duration = self.duration;
    c.elapsedAtSnapshot = self.elapsedAtSnapshot;
    c.snapshotMediaTime = self.snapshotMediaTime;
    c.playbackRate = self.playbackRate;
    c.artwork = self.artwork;
    return c;
}

- (NSString *)trackKey {
    return [NSString stringWithFormat:@"%@|%@|%@",
            (self.artist ?: @"").lowercaseString,
            (self.title ?: @"").lowercaseString,
            (self.album ?: @"").lowercaseString];
}

- (NSTimeInterval)interpolatedPlaybackTime {
    if (self.playbackRate <= 0.001) {
        return MAX(0.0, self.elapsedAtSnapshot);
    }
    CFTimeInterval delta = CACurrentMediaTime() - self.snapshotMediaTime;
    NSTimeInterval t = self.elapsedAtSnapshot + (delta * self.playbackRate);
    if (self.duration > 0.0 && t > self.duration) {
        return self.duration;
    }
    return MAX(0.0, t);
}

@end

@interface TargetResolver420 ()
@property (nonatomic, strong) NSMutableArray<HookRecord420 *> *records;
@property (nonatomic, strong, nullable) TrackState420 *mutableTrack;
@property (nonatomic, assign) NSUInteger blockedRequestsCount;
@property (nonatomic, assign) NSUInteger patchedResponsesCount;
@end

static os_unfair_lock gResolverLock = OS_UNFAIR_LOCK_INIT;

static BOOL ShouldBlockURL420(NSURL *url) {
    Config420 *cfg = Config420.shared;
    if (!cfg.adBlockEnabled || !url) return NO;
    NSString *abs = url.absoluteString.lowercaseString;

    if (cfg.lyricsApiBaseURL.length > 0 && [abs containsString:cfg.lyricsApiBaseURL.lowercaseString]) {
        return NO;
    }
    if ([abs containsString:@"lrclib.net"]) {
        return NO;
    }

    if (cfg.blockAudioAds && ([abs containsString:@"/ad-logic/"] ||
                              [abs containsString:@"ads-fa.spotify.com"] ||
                              [abs containsString:@"/ads/v"] ||
                              ([abs containsString:@"audio-ak-spotify-com"] && [abs containsString:@"ad"]))) {
        return YES;
    }
    if (cfg.blockBannerAds && ([abs containsString:@"/sponsored-recommendations/"] ||
                               [abs containsString:@"/ads-config/"] ||
                               [abs containsString:@"doubleclick.net"] ||
                               [abs containsString:@"googlesyndication.com"])) {
        return YES;
    }
    if (cfg.blockVideoAds && ([abs containsString:@"/video-ad"] || [abs containsString:@"ad-video"])) {
        return YES;
    }
    if (cfg.blockTelemetry && ([abs containsString:@"/gabo-receiver-service/"] ||
                               [abs containsString:@"/event-sender/"] ||
                               [abs containsString:@"adeventtracker.spotify.com"])) {
        return YES;
    }
    if (cfg.hideMerchAndEvents && ([abs containsString:@"/merch/"] || [abs containsString:@"/concerts/"])) {
        return YES;
    }
    if (cfg.hideCanvasVideos && [abs containsString:@"/canvaz-cache/"]) {
        return YES;
    }
    return NO;
}

static id RecursivelyPatchJSON420(id obj, Config420 *cfg, BOOL *didModify) {
    if ([obj isKindOfClass:[NSDictionary class]]) {
        NSMutableDictionary *mut = [obj mutableCopy];
        for (NSString *key in [obj allKeys]) {
            NSString *lk = key.lowercaseString;
            if (cfg.spoofPremiumJSONFlags && ([lk isEqualToString:@"catalogue"] || [lk isEqualToString:@"type"])) {
                if ([mut[key] isKindOfClass:[NSString class]] && [[mut[key] lowercaseString] isEqualToString:@"free"]) {
                    mut[key] = @"premium";
                    *didModify = YES;
                    continue;
                }
            }
            if (cfg.spoofPremiumJSONFlags && [lk isEqualToString:@"ads"]) {
                mut[key] = @"0";
                *didModify = YES;
                continue;
            }
            if (cfg.patchOnDemandJSON && [lk isEqualToString:@"on-demand"]) {
                mut[key] = @"1";
                *didModify = YES;
                continue;
            }
            if (cfg.disableForcedShuffleJSON && [lk isEqualToString:@"shuffle-restricted"]) {
                mut[key] = @"0";
                *didModify = YES;
                continue;
            }
            if (cfg.patchUnlimitedSkipsJSON && [lk isEqualToString:@"disable-skip-limit"]) {
                mut[key] = @"1";
                *didModify = YES;
                continue;
            }
            if (cfg.blockUpsells && ([lk isEqualToString:@"upsell"] || [lk isEqualToString:@"premium_upsell"])) {
                [mut removeObjectForKey:key];
                *didModify = YES;
                continue;
            }
            mut[key] = RecursivelyPatchJSON420(obj[key], cfg, didModify);
        }
        return mut;
    } else if ([obj isKindOfClass:[NSArray class]]) {
        NSMutableArray *arr = [NSMutableArray arrayWithCapacity:[obj count]];
        for (id item in (NSArray *)obj) {
            if (cfg.hidePodcastsSection && [item isKindOfClass:[NSDictionary class]]) {
                NSString *uri = [item[@"uri"] isKindOfClass:[NSString class]] ? item[@"uri"] : @"";
                if ([uri hasPrefix:@"spotify:show:"] || [uri hasPrefix:@"spotify:episode:"]) {
                    *didModify = YES;
                    continue;
                }
            }
            [arr addObject:RecursivelyPatchJSON420(item, cfg, didModify)];
        }
        return arr;
    }
    return obj;
}

static NSData *MaybePatchResponseData420(NSURL *url, NSURLResponse *response, NSData *data) {
    Config420 *cfg = Config420.shared;
    if (!cfg.enableCosmosJSONPatch || !data || data.length == 0 || data.length > 4 * 1024 * 1024) {
        return data;
    }
    NSString *abs = url.absoluteString.lowercaseString;
    if (!([abs containsString:@"spotify.com"] || [abs containsString:@"spclient"])) {
        return data;
    }
    NSString *mime = response.MIMEType.lowercaseString ?: @"";
    if (![mime containsString:@"json"]) {
        return data;
    }
    NSError *err = nil;
    id parsed = [NSJSONSerialization JSONObjectWithData:data options:0 error:&err];
    if (err || !parsed) return data;

    BOOL modified = NO;
    id patched = RecursivelyPatchJSON420(parsed, cfg, &modified);
    if (!modified) return data;

    NSData *outData = [NSJSONSerialization dataWithJSONObject:patched options:0 error:nil];
    if (outData) {
        os_unfair_lock_lock(&gResolverLock);
        TargetResolver420.shared.patchedResponsesCount += 1;
        os_unfair_lock_unlock(&gResolverLock);
        Log420(@"NET", @"Patched JSON response for %@", url.path ?: url.absoluteString);
        return outData;
    }
    return data;
}

@interface NSURLSession (Hooks420)
- (NSURLSessionDataTask *)s420_dataTaskWithRequest:(NSURLRequest *)request
                                 completionHandler:(void (^)(NSData *, NSURLResponse *, NSError *))completionHandler;
- (NSURLSessionDataTask *)s420_dataTaskWithURL:(NSURL *)url
                             completionHandler:(void (^)(NSData *, NSURLResponse *, NSError *))completionHandler;
@end

@implementation NSURLSession (Hooks420)

- (NSURLSessionDataTask *)s420_dataTaskWithRequest:(NSURLRequest *)request
                                 completionHandler:(void (^)(NSData *, NSURLResponse *, NSError *))completionHandler {
    if (ShouldBlockURL420(request.URL)) {
        os_unfair_lock_lock(&gResolverLock);
        TargetResolver420.shared.blockedRequestsCount += 1;
        os_unfair_lock_unlock(&gResolverLock);
        Log420(@"ADBLOCK", @"Blocked %@", request.URL.absoluteString);
        NSURL *emptyJSON = [NSURL URLWithString:@"data:application/json,%7B%7D"];
        NSURLRequest *stubReq = [NSURLRequest requestWithURL:emptyJSON];
        return [self s420_dataTaskWithRequest:stubReq completionHandler:completionHandler];
    }

    if (!completionHandler) {
        return [self s420_dataTaskWithRequest:request completionHandler:nil];
    }

    NSURL *reqURL = request.URL;
    void (^wrapped)(NSData *, NSURLResponse *, NSError *) = ^(NSData *data, NSURLResponse *resp, NSError *err) {
        NSData *finalData = err ? data : MaybePatchResponseData420(reqURL, resp, data);
        completionHandler(finalData, resp, err);
    };
    return [self s420_dataTaskWithRequest:request completionHandler:wrapped];
}

- (NSURLSessionDataTask *)s420_dataTaskWithURL:(NSURL *)url
                             completionHandler:(void (^)(NSData *, NSURLResponse *, NSError *))completionHandler {
    if (ShouldBlockURL420(url)) {
        os_unfair_lock_lock(&gResolverLock);
        TargetResolver420.shared.blockedRequestsCount += 1;
        os_unfair_lock_unlock(&gResolverLock);
        Log420(@"ADBLOCK", @"Blocked %@", url.absoluteString);
        NSURL *emptyJSON = [NSURL URLWithString:@"data:application/json,%7B%7D"];
        return [self s420_dataTaskWithURL:emptyJSON completionHandler:completionHandler];
    }
    if (!completionHandler) {
        return [self s420_dataTaskWithURL:url completionHandler:nil];
    }
    void (^wrapped)(NSData *, NSURLResponse *, NSError *) = ^(NSData *data, NSURLResponse *resp, NSError *err) {
        NSData *finalData = err ? data : MaybePatchResponseData420(url, resp, data);
        completionHandler(finalData, resp, err);
    };
    return [self s420_dataTaskWithURL:url completionHandler:wrapped];
}

@end

@interface MPNowPlayingInfoCenter (Hooks420)
- (void)s420_setNowPlayingInfo:(NSDictionary<NSString *, id> * _Nullable)nowPlayingInfo;
@end

@implementation MPNowPlayingInfoCenter (Hooks420)

- (void)s420_setNowPlayingInfo:(NSDictionary<NSString *, id> *)info {
    [self s420_setNowPlayingInfo:info];
    if (!info) return;

    NSString *title = [info[MPMediaItemPropertyTitle] isKindOfClass:[NSString class]] ? info[MPMediaItemPropertyTitle] : nil;
    if (title.length == 0) return;

    TrackState420 *state = [[TrackState420 alloc] init];
    state.title = title;
    state.artist = [info[MPMediaItemPropertyArtist] isKindOfClass:[NSString class]] ? info[MPMediaItemPropertyArtist] : @"";
    state.album = [info[MPMediaItemPropertyAlbumTitle] isKindOfClass:[NSString class]] ? info[MPMediaItemPropertyAlbumTitle] : @"";
    state.duration = [info[MPMediaItemPropertyPlaybackDuration] doubleValue];
    state.elapsedAtSnapshot = [info[MPNowPlayingInfoPropertyElapsedPlaybackTime] doubleValue];
    state.playbackRate = info[MPNowPlayingInfoPropertyPlaybackRate] ? [info[MPNowPlayingInfoPropertyPlaybackRate] doubleValue] : 1.0;
    state.snapshotMediaTime = CACurrentMediaTime();

    MPMediaItemArtwork *art = info[MPMediaItemPropertyArtwork];
    if ([art isKindOfClass:[MPMediaItemArtwork class]]) {
        state.artwork = [art imageWithSize:CGSizeMake(300, 300)];
    }

    os_unfair_lock_lock(&gResolverLock);
    TargetResolver420.shared.mutableTrack = state;
    os_unfair_lock_unlock(&gResolverLock);

    dispatch_async(dispatch_get_main_queue(), ^{
        [[NSNotificationCenter defaultCenter] postNotificationName:kTrackDidUpdateNotification420 object:state];
    });
}

@end

@implementation TargetResolver420

+ (instancetype)shared {
    static TargetResolver420 *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[TargetResolver420 alloc] init];
    });
    return instance;
}

- (instancetype)init {
    if ((self = [super init])) {
        _records = [NSMutableArray array];
    }
    return self;
}

- (void)recordHook:(NSString *)name cls:(NSString *)cls sel:(NSString *)sel status:(HookStatus420)status detail:(NSString *)detail {
    HookRecord420 *r = [HookRecord420 new];
    r.name = name; r.targetClass = cls; r.selectorName = sel; r.status = status; r.detail = detail;
    os_unfair_lock_lock(&gResolverLock);
    [self.records addObject:r];
    os_unfair_lock_unlock(&gResolverLock);
}

- (void)installNetworkHooks {
    Class localSessionCls = NSClassFromString(@"__NSURLSessionLocal") ?: [NSURLSession class];
    BOOL okReq = SwizzleInstanceMethod420(localSessionCls,
                                          @selector(dataTaskWithRequest:completionHandler:),
                                          @selector(s420_dataTaskWithRequest:completionHandler:));
    BOOL okURL = SwizzleInstanceMethod420(localSessionCls,
                                          @selector(dataTaskWithURL:completionHandler:),
                                          @selector(s420_dataTaskWithURL:completionHandler:));
    [self recordHook:@"NSURLSession Interceptor"
                 cls:NSStringFromClass(localSessionCls)
                 sel:@"dataTaskWithRequest:completionHandler:"
              status:(okReq || okURL) ? HookStatusActive : HookStatusUnresolved
              detail:(okReq || okURL) ? @"Active (AdBlock + JSON patcher)" : @"Failed to swizzle concrete NSURLSession"];
    Log420(@"INIT", @"Network hooks installed: req=%d url=%d", okReq, okURL);
}

- (void)installNowPlayingHooks {
    BOOL ok = SwizzleInstanceMethod420([MPNowPlayingInfoCenter class],
                                       @selector(setNowPlayingInfo:),
                                       @selector(s420_setNowPlayingInfo:));
    [self recordHook:@"NowPlaying Track Sync"
                 cls:@"MPNowPlayingInfoCenter"
                 sel:@"setNowPlayingInfo:"
              status:ok ? HookStatusActive : HookStatusUnresolved
              detail:ok ? @"Active (Track + Artwork + Time)" : @"Swizzle failed"];
    Log420(@"INIT", @"NowPlaying hook installed: %d", ok);
}

- (void)probeSpotifyRuntime {
    NSArray<NSString *> *cosmosMatches = FindClassesMatching420(@"Cosmos", 12);
    NSArray<NSString *> *ucsMatches = FindClassesMatching420(@"UserCapabilities", 8);
    NSArray<NSString *> *playerMatches = FindClassesMatching420(@"SPTPlayer", 12);

    [self recordHook:@"Spotify Protobuf/UCS (Target-Specific)"
                 cls:ucsMatches.firstObject ?: @"Unknown (not bound)"
                 sel:@"Build-dependent"
              status:HookStatusUnresolved
              detail:[NSString stringWithFormat:@"Observed %lu Cosmos / %lu UCS / %lu SPTPlayer classes. Bind exact Protobuf wire hook for this IPA build.",
                      (unsigned long)cosmosMatches.count,
                      (unsigned long)ucsMatches.count,
                      (unsigned long)playerMatches.count]];
}

- (TrackState420 *)currentTrack {
    os_unfair_lock_lock(&gResolverLock);
    TrackState420 *copy = [self.mutableTrack copy];
    os_unfair_lock_unlock(&gResolverLock);
    return copy;
}

- (NSArray<HookRecord420 *> *)hookRecords {
    os_unfair_lock_lock(&gResolverLock);
    NSArray<HookRecord420 *> *copy = [self.records copy];
    os_unfair_lock_unlock(&gResolverLock);
    return copy;
}

@end
