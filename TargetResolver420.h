#pragma once
#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

extern NSNotificationName const kTrackDidUpdateNotification420;

typedef NS_ENUM(NSInteger, HookStatus420) {
    HookStatusActive = 0,
    HookStatusUnresolved,
    HookStatusDisabled
};

@interface HookRecord420 : NSObject
@property (nonatomic, copy) NSString *name;
@property (nonatomic, copy) NSString *targetClass;
@property (nonatomic, copy) NSString *selectorName;
@property (nonatomic, assign) HookStatus420 status;
@property (nonatomic, copy) NSString *detail;
@end

@interface TrackState420 : NSObject <NSCopying>
@property (nonatomic, copy) NSString *title;
@property (nonatomic, copy) NSString *artist;
@property (nonatomic, copy) NSString *album;
@property (nonatomic, assign) NSTimeInterval duration;
@property (nonatomic, assign) NSTimeInterval elapsedAtSnapshot;
@property (nonatomic, assign) CFTimeInterval snapshotMediaTime;
@property (nonatomic, assign) double playbackRate;
@property (nonatomic, strong, nullable) UIImage *artwork;

- (NSString *)trackKey;
- (NSTimeInterval)interpolatedPlaybackTime;
@end

@interface TargetResolver420 : NSObject

+ (instancetype)shared;

@property (nonatomic, readonly, nullable) TrackState420 *currentTrack;
@property (nonatomic, readonly) NSUInteger blockedRequestsCount;
@property (nonatomic, readonly) NSUInteger patchedResponsesCount;

- (void)installNetworkHooks;
- (void)installNowPlayingHooks;
- (void)probeSpotifyRuntime;
- (NSArray<HookRecord420 *> *)hookRecords;

@end

NS_ASSUME_NONNULL_END
