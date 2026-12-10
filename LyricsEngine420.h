#pragma once
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import "TargetResolver420.h"

NS_ASSUME_NONNULL_BEGIN

@interface LyricLine420 : NSObject
@property (nonatomic, assign) NSTimeInterval timestamp;
@property (nonatomic, copy) NSString *text;
@end

@interface LyricsDocument420 : NSObject
@property (nonatomic, copy) NSString *trackKey;
@property (nonatomic, copy) NSString *provider;
@property (nonatomic, assign) BOOL synced;
@property (nonatomic, copy) NSArray<LyricLine420 *> *lines;
@end

@interface LyricsEngine420 : NSObject

+ (instancetype)shared;

+ (NSArray<LyricLine420 *> *)parseLRC:(NSString *)lrcText;
- (NSInteger)activeLineIndexInDocument:(LyricsDocument420 *)doc atTime:(NSTimeInterval)time;

- (void)fetchLyricsForTrack:(TrackState420 *)track
                 completion:(void (^)(LyricsDocument420 * _Nullable doc, NSError * _Nullable error))completion;

- (void)testAPIKeyWithCompletion:(void (^)(BOOL ok, NSString *summary))completion;
- (void)clearCache;

@end

@interface LyricsViewController420 : UIViewController
@end

NS_ASSUME_NONNULL_END
