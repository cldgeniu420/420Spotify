#import "LyricsEngine420.h"
#import "Config420.h"
#import "Swizzle420.h"
#import "LiquidGlass420.h"
#import <QuartzCore/QuartzCore.h>

@implementation LyricLine420
@end

@implementation LyricsDocument420
@end

@interface LyricsEngine420 ()
@property (nonatomic, strong) NSCache<NSString *, LyricsDocument420 *> *cache;
@property (nonatomic, strong) NSURLSession *session;
@end

@implementation LyricsEngine420

+ (instancetype)shared {
    static LyricsEngine420 *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[LyricsEngine420 alloc] init];
    });
    return instance;
}

- (instancetype)init {
    if ((self = [super init])) {
        _cache = [[NSCache alloc] init];
        _cache.countLimit = 100;
        NSURLSessionConfiguration *cfg = [NSURLSessionConfiguration defaultSessionConfiguration];
        cfg.timeoutIntervalForRequest = 10.0;
        _session = [NSURLSession sessionWithConfiguration:cfg];
    }
    return self;
}

+ (NSArray<LyricLine420 *> *)parseLRC:(NSString *)lrcText {
    if (lrcText.length == 0) return @[];
    NSMutableArray<LyricLine420 *> *result = [NSMutableArray array];
    NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:@"\\[(\\d{1,3}):(\\d{2})(?:\\.(\\d{1,3}))?\\]"
                                                                           options:0
                                                                             error:nil];
    NSArray<NSString *> *rawLines = [lrcText componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]];
    for (NSString *raw in rawLines) {
        NSArray<NSTextCheckingResult *> *matches = [regex matchesInString:raw options:0 range:NSMakeRange(0, raw.length)];
        if (matches.count == 0) continue;

        NSTextCheckingResult *lastMatch = matches.lastObject;
        NSUInteger textStart = NSMaxRange(lastMatch.range);
        NSString *text = (textStart < raw.length)
            ? [[raw substringFromIndex:textStart] stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]]
            : @"";
        if (text.length == 0) text = @"•••";

        for (NSTextCheckingResult *m in matches) {
            double mins = [[raw substringWithRange:[m rangeAtIndex:1]] doubleValue];
            double secs = [[raw substringWithRange:[m rangeAtIndex:2]] doubleValue];
            double frac = 0.0;
            NSRange rFrac = [m rangeAtIndex:3];
            if (rFrac.location != NSNotFound) {
                NSString *fs = [raw substringWithRange:rFrac];
                if (fs.length == 1) frac = fs.doubleValue / 10.0;
                else if (fs.length == 2) frac = fs.doubleValue / 100.0;
                else frac = fs.doubleValue / 1000.0;
            }
            LyricLine420 *line = [LyricLine420 new];
            line.timestamp = mins * 60.0 + secs + frac;
            line.text = text;
            [result addObject:line];
        }
    }

    [result sortUsingComparator:^NSComparisonResult(LyricLine420 *a, LyricLine420 *b) {
        if (a.timestamp < b.timestamp) return NSOrderedAscending;
        if (a.timestamp > b.timestamp) return NSOrderedDescending;
        return NSOrderedSame;
    }];
    return result;
}

- (NSInteger)activeLineIndexInDocument:(LyricsDocument420 *)doc atTime:(NSTimeInterval)time {
    if (!doc || !doc.synced || doc.lines.count == 0) return -1;
    NSTimeInterval adjusted = time + (Config420.shared.lyricsTimeOffsetMs / 1000.0);
    NSInteger lo = 0;
    NSInteger hi = (NSInteger)doc.lines.count - 1;
    NSInteger ans = -1;
    while (lo <= hi) {
        NSInteger mid = lo + (hi - lo) / 2;
        if (doc.lines[mid].timestamp <= adjusted) {
            ans = mid;
            lo = mid + 1;
        } else {
            hi = mid - 1;
        }
    }
    return ans;
}

- (nullable LyricsDocument420 *)documentFromJSONData:(NSData *)data
                                            trackKey:(NSString *)trackKey
                                            provider:(NSString *)provider {
    id json = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
    if ([json isKindOfClass:[NSArray class]]) {
        json = [(NSArray *)json firstObject];
    }
    if (![json isKindOfClass:[NSDictionary class]]) return nil;
    NSDictionary *dict = (NSDictionary *)json;

    NSString *syncedStr = nil;
    if ([dict[@"syncedLyrics"] isKindOfClass:[NSString class]]) syncedStr = dict[@"syncedLyrics"];
    else if ([dict[@"lrc"] isKindOfClass:[NSString class]]) syncedStr = dict[@"lrc"];
    else if ([dict[@"lyrics"] isKindOfClass:[NSString class]] && [dict[@"lyrics"] containsString:@"["]) syncedStr = dict[@"lyrics"];

    if (syncedStr.length > 0) {
        NSArray<LyricLine420 *> *parsed = [LyricsEngine420 parseLRC:syncedStr];
        if (parsed.count > 0) {
            LyricsDocument420 *doc = [LyricsDocument420 new];
            doc.trackKey = trackKey;
            doc.provider = provider;
            doc.synced = YES;
            doc.lines = parsed;
            return doc;
        }
    }

    if ([dict[@"lines"] isKindOfClass:[NSArray class]]) {
        NSMutableArray<LyricLine420 *> *lines = [NSMutableArray array];
        for (id item in dict[@"lines"]) {
            if (![item isKindOfClass:[NSDictionary class]]) continue;
            NSString *txt = [item[@"text"] isKindOfClass:[NSString class]] ? item[@"text"] :
                            ([item[@"words"] isKindOfClass:[NSString class]] ? item[@"words"] : nil);
            if (txt.length == 0) continue;
            LyricLine420 *l = [LyricLine420 new];
            double t = 0.0;
            if (item[@"time"]) t = [item[@"time"] doubleValue];
            else if (item[@"startTimeMs"]) t = [item[@"startTimeMs"] doubleValue] / 1000.0;
            l.timestamp = t;
            l.text = txt;
            [lines addObject:l];
        }
        if (lines.count > 0) {
            LyricsDocument420 *doc = [LyricsDocument420 new];
            doc.trackKey = trackKey;
            doc.provider = provider;
            doc.synced = YES;
            doc.lines = lines;
            return doc;
        }
    }

    NSString *plain = [dict[@"plainLyrics"] isKindOfClass:[NSString class]] ? dict[@"plainLyrics"] :
                      ([dict[@"lyrics"] isKindOfClass:[NSString class]] ? dict[@"lyrics"] : nil);
    if (plain.length > 0) {
        NSMutableArray<LyricLine420 *> *lines = [NSMutableArray array];
        for (NSString *raw in [plain componentsSeparatedByCharactersInSet:[NSCharacterSet newlineCharacterSet]]) {
            NSString *trimmed = [raw stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceCharacterSet]];
            if (trimmed.length == 0) continue;
            LyricLine420 *l = [LyricLine420 new];
            l.timestamp = 0;
            l.text = trimmed;
            [lines addObject:l];
        }
        if (lines.count > 0) {
            LyricsDocument420 *doc = [LyricsDocument420 new];
            doc.trackKey = trackKey;
            doc.provider = provider;
            doc.synced = NO;
            doc.lines = lines;
            return doc;
        }
    }
    return nil;
}

- (nullable NSURLRequest *)buildCustomRequestForTrack:(TrackState420 *)track {
    Config420 *cfg = Config420.shared;
    NSURLComponents *comp = [NSURLComponents componentsWithString:cfg.lyricsApiBaseURL];
    if (!comp) return nil;
    NSMutableArray<NSURLQueryItem *> *items = [NSMutableArray arrayWithArray:comp.queryItems ?: @[]];
    [items addObject:[NSURLQueryItem queryItemWithName:@"artist" value:track.artist ?: @""]];
    [items addObject:[NSURLQueryItem queryItemWithName:@"track" value:track.title ?: @""]];
    if (track.album.length > 0) [items addObject:[NSURLQueryItem queryItemWithName:@"album" value:track.album]];
    if (track.duration > 0) [items addObject:[NSURLQueryItem queryItemWithName:@"duration" value:[NSString stringWithFormat:@"%ld", (long)llround(track.duration)]]];
    comp.queryItems = items;

    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:comp.URL];
    req.HTTPMethod = @"GET";
    [req setValue:@"application/json" forHTTPHeaderField:@"Accept"];

    NSString *key = [cfg.lyricsApiKey stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (key.length > 0) {
        NSString *hdr = cfg.lyricsApiKeyHeader.length > 0 ? cfg.lyricsApiKeyHeader : @"Authorization";
        if ([hdr.lowercaseString isEqualToString:@"authorization"] && ![key.lowercaseString hasPrefix:@"bearer "]) {
            [req setValue:[@"Bearer " stringByAppendingString:key] forHTTPHeaderField:hdr];
        } else {
            [req setValue:key forHTTPHeaderField:hdr];
        }
    }
    return req;
}

- (void)fetchFromLRCLIB:(TrackState420 *)track
             completion:(void (^)(LyricsDocument420 * _Nullable, NSError * _Nullable))completion {
    NSURLComponents *comp = [NSURLComponents componentsWithString:@"https://lrclib.net/api/get"];
    NSMutableArray<NSURLQueryItem *> *items = [NSMutableArray array];
    [items addObject:[NSURLQueryItem queryItemWithName:@"artist_name" value:track.artist ?: @""]];
    [items addObject:[NSURLQueryItem queryItemWithName:@"track_name" value:track.title ?: @""]];
    if (track.album.length > 0) [items addObject:[NSURLQueryItem queryItemWithName:@"album_name" value:track.album]];
    if (track.duration > 0) [items addObject:[NSURLQueryItem queryItemWithName:@"duration" value:[NSString stringWithFormat:@"%ld", (long)llround(track.duration)]]];
    comp.queryItems = items;

    NSMutableURLRequest *req = [NSMutableURLRequest requestWithURL:comp.URL];
    [req setValue:@"420-Spotify-iOS/1.0" forHTTPHeaderField:@"User-Agent"];

    NSString *key = track.trackKey;
    [[self.session dataTaskWithRequest:req completionHandler:^(NSData *data, NSURLResponse *resp, NSError *err) {
        if (err || !data) {
            dispatch_async(dispatch_get_main_queue(), ^{ completion(nil, err); });
            return;
        }
        LyricsDocument420 *doc = [self documentFromJSONData:data trackKey:key provider:@"LRCLIB"];
        if (doc) [self.cache setObject:doc forKey:key];
        dispatch_async(dispatch_get_main_queue(), ^{ completion(doc, nil); });
    }] resume];
}

- (void)fetchLyricsForTrack:(TrackState420 *)track
                 completion:(void (^)(LyricsDocument420 * _Nullable, NSError * _Nullable))completion {
    if (!track || track.title.length == 0) {
        completion(nil, nil);
        return;
    }
    NSString *key = track.trackKey;
    LyricsDocument420 *cached = [self.cache objectForKey:key];
    if (cached) {
        completion(cached, nil);
        return;
    }

    Config420 *cfg = Config420.shared;
    if (cfg.lyricsUseCustomAPI && cfg.lyricsApiBaseURL.length > 0) {
        NSURLRequest *req = [self buildCustomRequestForTrack:track];
        if (req) {
            [[self.session dataTaskWithRequest:req completionHandler:^(NSData *data, NSURLResponse *resp, NSError *err) {
                LyricsDocument420 *doc = (!err && data) ? [self documentFromJSONData:data trackKey:key provider:@"Custom API"] : nil;
                if (doc) {
                    [self.cache setObject:doc forKey:key];
                    dispatch_async(dispatch_get_main_queue(), ^{ completion(doc, nil); });
                    return;
                }
                if (cfg.lyricsFallbackLRCLIB) {
                    [self fetchFromLRCLIB:track completion:completion];
                } else {
                    dispatch_async(dispatch_get_main_queue(), ^{ completion(nil, err); });
                }
            }] resume];
            return;
        }
    }

    if (cfg.lyricsFallbackLRCLIB) {
        [self fetchFromLRCLIB:track completion:completion];
    } else {
        completion(nil, nil);
    }
}

- (void)testAPIKeyWithCompletion:(void (^)(BOOL, NSString *))completion {
    TrackState420 *probe = [TrackState420 new];
    probe.artist = @"Daft Punk";
    probe.title = @"Instant Crush";
    probe.duration = 337;

    NSURLRequest *req = [self buildCustomRequestForTrack:probe];
    if (!req) {
        completion(NO, @"Invalid Custom Lyrics API URL.");
        return;
    }
    CFTimeInterval start = CACurrentMediaTime();
    [[self.session dataTaskWithRequest:req completionHandler:^(NSData *data, NSURLResponse *resp, NSError *err) {
        double ms = (CACurrentMediaTime() - start) * 1000.0;
        NSHTTPURLResponse *http = [resp isKindOfClass:[NSHTTPURLResponse class]] ? (NSHTTPURLResponse *)resp : nil;
        if (err) {
            dispatch_async(dispatch_get_main_queue(), ^{
                completion(NO, [NSString stringWithFormat:@"Network error: %@ (%.0f ms)", err.localizedDescription, ms]);
            });
            return;
        }
        LyricsDocument420 *doc = data ? [self documentFromJSONData:data trackKey:@"test" provider:@"Custom API"] : nil;
        BOOL ok = (http.statusCode >= 200 && http.statusCode < 300 && doc != nil);
        NSString *msg = [NSString stringWithFormat:@"HTTP %ld | %.0f ms | Parsed %lu lines (%@)",
                         (long)http.statusCode, ms, (unsigned long)doc.lines.count, doc.synced ? @"synced" : @"plain/none"];
        dispatch_async(dispatch_get_main_queue(), ^{ completion(ok, msg); });
    }] resume];
}

- (void)clearCache {
    [self.cache removeAllObjects];
}

@end

// MARK: - Fullscreen Apple Music-Style Synced Lyrics View Controller

@interface LyricsViewController420 () <UITableViewDataSource, UITableViewDelegate>
@property (nonatomic, strong) MeshBackdropView420 *meshBG;
@property (nonatomic, strong) LiquidGlassView420 *headerGlass;
@property (nonatomic, strong) UIImageView *artView;
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *artistLabel;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) CADisplayLink *displayLink;
@property (nonatomic, strong, nullable) LyricsDocument420 *document;
@property (nonatomic, copy, nullable) NSString *loadedTrackKey;
@property (nonatomic, assign) NSInteger activeIndex;
@end

@implementation LyricsViewController420

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor blackColor];
    self.activeIndex = -1;

    self.meshBG = [[MeshBackdropView420 alloc] initWithFrame:self.view.bounds];
    self.meshBG.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self.view addSubview:self.meshBG];

    self.headerGlass = [[LiquidGlassView420 alloc] initWithFrame:CGRectZero];
    self.headerGlass.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.headerGlass];

    self.artView = [[UIImageView alloc] init];
    self.artView.translatesAutoresizingMaskIntoConstraints = NO;
    self.artView.contentMode = UIViewContentModeScaleAspectFill;
    self.artView.clipsToBounds = YES;
    self.artView.layer.cornerRadius = 10;
    self.artView.layer.cornerCurve = kCACornerCurveContinuous;
    self.artView.backgroundColor = [UIColor colorWithWhite:1 alpha:0.1];

    self.titleLabel = [[UILabel alloc] init];
    self.titleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.titleLabel.font = [UIFont systemFontOfSize:17 weight:UIFontWeightBold];
    self.titleLabel.textColor = [UIColor whiteColor];

    self.artistLabel = [[UILabel alloc] init];
    self.artistLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.artistLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
    self.artistLabel.textColor = [UIColor colorWithWhite:1 alpha:0.75];

    self.statusLabel = [[UILabel alloc] init];
    self.statusLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.statusLabel.font = [UIFont monospacedSystemFontOfSize:11 weight:UIFontWeightMedium];
    self.statusLabel.textColor = [UIColor colorWithWhite:1 alpha:0.6];

    UIButton *closeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    closeBtn.translatesAutoresizingMaskIntoConstraints = NO;
    [closeBtn setImage:[UIImage systemImageNamed:@"xmark.circle.fill"] forState:UIControlStateNormal];
    closeBtn.tintColor = [UIColor colorWithWhite:1 alpha:0.85];
    [closeBtn addTarget:self action:@selector(closeTapped) forControlEvents:UIControlEventTouchUpInside];

    [self.headerGlass.contentContainer addSubview:self.artView];
    [self.headerGlass.contentContainer addSubview:self.titleLabel];
    [self.headerGlass.contentContainer addSubview:self.artistLabel];
    [self.headerGlass.contentContainer addSubview:self.statusLabel];
    [self.headerGlass.contentContainer addSubview:closeBtn];

    self.tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.tableView.translatesAutoresizingMaskIntoConstraints = NO;
    self.tableView.backgroundColor = [UIColor clearColor];
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.tableView.showsVerticalScrollIndicator = NO;
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    self.tableView.contentInset = UIEdgeInsetsMake(40, 0, 140, 0);
    [self.view addSubview:self.tableView];

    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [self.headerGlass.topAnchor constraintEqualToAnchor:safe.topAnchor constant:12],
        [self.headerGlass.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:16],
        [self.headerGlass.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-16],
        [self.headerGlass.heightAnchor constraintEqualToConstant:76],

        [self.artView.leadingAnchor constraintEqualToAnchor:self.headerGlass.contentContainer.leadingAnchor constant:12],
        [self.artView.centerYAnchor constraintEqualToAnchor:self.headerGlass.contentContainer.centerYAnchor],
        [self.artView.widthAnchor constraintEqualToConstant:52],
        [self.artView.heightAnchor constraintEqualToConstant:52],

        [closeBtn.trailingAnchor constraintEqualToAnchor:self.headerGlass.contentContainer.trailingAnchor constant:-12],
        [closeBtn.centerYAnchor constraintEqualToAnchor:self.headerGlass.contentContainer.centerYAnchor],
        [closeBtn.widthAnchor constraintEqualToConstant:34],
        [closeBtn.heightAnchor constraintEqualToConstant:34],

        [self.titleLabel.leadingAnchor constraintEqualToAnchor:self.artView.trailingAnchor constant:12],
        [self.titleLabel.trailingAnchor constraintEqualToAnchor:closeBtn.leadingAnchor constant:-8],
        [self.titleLabel.topAnchor constraintEqualToAnchor:self.artView.topAnchor constant:2],

        [self.artistLabel.leadingAnchor constraintEqualToAnchor:self.titleLabel.leadingAnchor],
        [self.artistLabel.trailingAnchor constraintEqualToAnchor:self.titleLabel.trailingAnchor],
        [self.artistLabel.topAnchor constraintEqualToAnchor:self.titleLabel.bottomAnchor constant:2],

        [self.statusLabel.leadingAnchor constraintEqualToAnchor:self.titleLabel.leadingAnchor],
        [self.statusLabel.trailingAnchor constraintEqualToAnchor:self.titleLabel.trailingAnchor],
        [self.statusLabel.topAnchor constraintEqualToAnchor:self.artistLabel.bottomAnchor constant:2],

        [self.tableView.topAnchor constraintEqualToAnchor:self.headerGlass.bottomAnchor constant:8],
        [self.tableView.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [self.tableView.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [self.tableView.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
    ]];

    [[NSNotificationCenter defaultCenter] addObserver:self
                                             selector:@selector(handleTrackUpdate:)
                                                 name:kTrackDidUpdateNotification420
                                               object:nil];
    [self reloadForTrack:TargetResolver420.shared.currentTrack];
}

- (void)viewDidAppear:(BOOL)animated {
    [super viewDidAppear:animated];
    if (Config420.shared.lyricsKeepScreenAwake) {
        [UIApplication sharedApplication].idleTimerDisabled = YES;
    }
    [self.meshBG startAnimation];
    self.displayLink = [CADisplayLink displayLinkWithTarget:self selector:@selector(tickSync)];
    [self.displayLink addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [UIApplication sharedApplication].idleTimerDisabled = NO;
    [self.displayLink invalidate];
    self.displayLink = nil;
    [self.meshBG stopAnimation];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
}

- (void)closeTapped {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)handleTrackUpdate:(NSNotification *)note {
    TrackState420 *track = [note.object isKindOfClass:[TrackState420 class]] ? note.object : TargetResolver420.shared.currentTrack;
    [self reloadForTrack:track];
}

- (void)reloadForTrack:(TrackState420 * _Nullable)track {
    if (!track || track.title.length == 0) {
        self.titleLabel.text = @"Nothing Playing";
        self.artistLabel.text = @"Start a song in Spotify";
        self.statusLabel.text = @"420 Lyrics Engine";
        return;
    }
    self.titleLabel.text = track.title;
    self.artistLabel.text = track.artist.length > 0 ? track.artist : @"Unknown Artist";
    if (track.artwork) {
        self.artView.image = track.artwork;
        if (Config420.shared.lyricsDynamicMeshBG) {
            [self.meshBG updateWithArtwork:track.artwork];
        }
    }

    if ([self.loadedTrackKey isEqualToString:track.trackKey]) return;
    self.loadedTrackKey = track.trackKey;
    self.document = nil;
    self.activeIndex = -1;
    self.statusLabel.text = @"Loading lyrics...";
    [self.tableView reloadData];

    __weak typeof(self) weakSelf = self;
    [LyricsEngine420.shared fetchLyricsForTrack:track completion:^(LyricsDocument420 *doc, NSError *err) {
        __strong typeof(weakSelf) s = weakSelf;
        if (!s || ![s.loadedTrackKey isEqualToString:track.trackKey]) return;
        s.document = doc;
        if (doc) {
            s.statusLabel.text = [NSString stringWithFormat:@"%@ • %@", doc.provider, doc.synced ? @"Synced" : @"Unsynced"];
        } else {
            s.statusLabel.text = err ? err.localizedDescription : @"Lyrics not found for this track";
        }
        [s.tableView reloadData];
    }];
}

- (void)tickSync {
    if (!self.document || !self.document.synced) return;
    TrackState420 *track = TargetResolver420.shared.currentTrack;
    if (!track) return;

    NSInteger idx = [LyricsEngine420.shared activeLineIndexInDocument:self.document atTime:track.interpolatedPlaybackTime];
    if (idx != self.activeIndex && idx >= 0 && idx < (NSInteger)self.document.lines.count) {
        NSInteger prev = self.activeIndex;
        self.activeIndex = idx;

        NSMutableArray<NSIndexPath *> *paths = [NSMutableArray array];
        if (prev >= 0 && prev < (NSInteger)self.document.lines.count) {
            [paths addObject:[NSIndexPath indexPathForRow:prev inSection:0]];
        }
        [paths addObject:[NSIndexPath indexPathForRow:idx inSection:0]];
        [self.tableView reloadRowsAtIndexPaths:paths withRowAnimation:UITableViewRowAnimationNone];

        if (Config420.shared.lyricsAutoScroll && !self.tableView.isDragging && !self.tableView.isDecelerating) {
            NSIndexPath *ip = [NSIndexPath indexPathForRow:idx inSection:0];
            [self.tableView scrollToRowAtIndexPath:ip atScrollPosition:UITableViewScrollPositionMiddle animated:YES];
        }
    }
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return (NSInteger)self.document.lines.count;
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *cid = @"LyricCell420";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:cid];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:cid];
        cell.backgroundColor = [UIColor clearColor];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        cell.textLabel.numberOfLines = 0;
    }

    LyricLine420 *line = self.document.lines[indexPath.row];
    BOOL isActive = (!self.document.synced) || (indexPath.row == self.activeIndex);
    float baseSize = Config420.shared.lyricsFontSize;

    cell.textLabel.text = line.text;
    cell.textLabel.font = [UIFont systemFontOfSize:(isActive ? baseSize : baseSize * 0.88f)
                                            weight:(isActive ? UIFontWeightHeavy : UIFontWeightBold)];
    cell.textLabel.textColor = isActive
        ? [UIColor whiteColor]
        : [UIColor colorWithWhite:1.0 alpha:(Config420.shared.lyricsBlurInactiveLines ? 0.34 : 0.62)];

    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    LyricLine420 *line = self.document.lines[indexPath.row];
    [UIPasteboard generalPasteboard].string = line.text;
    if (Config420.shared.hapticFeedbackEnabled) {
        [[[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight] impactOccurred];
    }
    self.statusLabel.text = @"Copied line to clipboard";
}

@end
