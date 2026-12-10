#import "Swizzle420.h"
#import "Config420.h"
#import <os/lock.h>

static os_unfair_lock gLogLock = OS_UNFAIR_LOCK_INIT;
static NSMutableArray<NSString *> *gLogs = nil;

BOOL SwizzleInstanceMethod420(Class cls, SEL originalSel, SEL swizzledSel) {
    if (!cls) return NO;
    Method orig = class_getInstanceMethod(cls, originalSel);
    Method swiz = class_getInstanceMethod(cls, swizzledSel);
    if (!orig || !swiz) return NO;

    BOOL added = class_addMethod(cls, originalSel, method_getImplementation(swiz), method_getTypeEncoding(swiz));
    if (added) {
        class_replaceMethod(cls, swizzledSel, method_getImplementation(orig), method_getTypeEncoding(orig));
    } else {
        method_exchangeImplementations(orig, swiz);
    }
    return YES;
}

BOOL SwizzleClassMethod420(Class cls, SEL originalSel, SEL swizzledSel) {
    if (!cls) return NO;
    return SwizzleInstanceMethod420(object_getClass((id)cls), originalSel, swizzledSel);
}

NSArray<NSString *> *FindClassesMatching420(NSString *substring, NSUInteger limit) {
    NSMutableArray<NSString *> *matches = [NSMutableArray array];
    int count = objc_getClassList(NULL, 0);
    if (count <= 0) return matches;

    Class *classes = (Class *)calloc((size_t)count, sizeof(Class));
    if (!classes) return matches;

    count = objc_getClassList(classes, count);
    for (int i = 0; i < count && matches.count < limit; i++) {
        const char *name = class_getName(classes[i]);
        if (!name) continue;
        NSString *nsName = [NSString stringWithUTF8String:name];
        if (nsName && [nsName rangeOfString:substring options:NSCaseInsensitiveSearch].location != NSNotFound) {
            [matches addObject:nsName];
        }
    }
    free(classes);
    return matches;
}

void Log420(NSString *category, NSString *format, ...) {
    va_list args;
    va_start(args, format);
    NSString *msg = [[NSString alloc] initWithFormat:format arguments:args];
    va_end(args);

    static dispatch_once_t onceToken;
    static NSDateFormatter *sharedDF = nil;
    dispatch_once(&onceToken, ^{
        sharedDF = [[NSDateFormatter alloc] init];
        sharedDF.dateFormat = @"HH:mm:ss";
    });

    NSString *line = [NSString stringWithFormat:@"[%@][%@] %@", [sharedDF stringFromDate:[NSDate date]], category, msg];
    os_unfair_lock_lock(&gLogLock);
    if (!gLogs) gLogs = [NSMutableArray arrayWithCapacity:200];
    [gLogs addObject:line];
    if (gLogs.count > 200) [gLogs removeObjectAtIndex:0];
    os_unfair_lock_unlock(&gLogLock);

    if (Config420.shared.debugLoggingEnabled) {
        NSLog(@"[420] %@", line);
    }
}

NSArray<NSString *> *RecentLogs420(void) {
    os_unfair_lock_lock(&gLogLock);
    NSArray<NSString *> *copy = gLogs ? [gLogs copy] : @[];
    os_unfair_lock_unlock(&gLogLock);
    return copy;
}
