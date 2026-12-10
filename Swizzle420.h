#pragma once
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

NS_ASSUME_NONNULL_BEGIN

BOOL SwizzleInstanceMethod420(Class _Nullable cls, SEL originalSel, SEL swizzledSel);
BOOL SwizzleClassMethod420(Class _Nullable cls, SEL originalSel, SEL swizzledSel);
NSArray<NSString *> *FindClassesMatching420(NSString *substring, NSUInteger limit);
void Log420(NSString *category, NSString *format, ...) NS_FORMAT_FUNCTION(2, 3);
NSArray<NSString *> *RecentLogs420(void);

NS_ASSUME_NONNULL_END
