// HIShared.m — HideInstants 1.0.1 (com.anhdang.hideinstants)
#import "HIShared.h"
#import <dispatch/dispatch.h>

static NSArray<NSString *> *HILogFilePaths(void) {
    return @[
        @"/var/mobile/Library/Preferences/HideInstants.log",
        @"/var/jb/var/mobile/Library/Preferences/HideInstants.log",
        @"/var/tmp/HideInstants.log"
    ];
}

static NSArray<NSString *> *HIPrefsFilePaths(void) {
    return @[
        @"/var/jb/var/mobile/Library/Preferences/com.anhdang.hideinstants.plist",
        @"/var/mobile/Library/Preferences/com.anhdang.hideinstants.plist",
        @"/var/jb/Library/Preferences/com.anhdang.hideinstants.plist",
        @"/Library/Preferences/com.anhdang.hideinstants.plist"
    ];
}

#pragma mark - Nhat ky

static NSMutableArray<NSString *> *gHILogLines = nil;

static NSObject *HILogLock(void) {
    static NSObject *lock = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        lock = [[NSObject alloc] init];
    });
    return lock;
}

static void HILoadLogLinesIfNeeded(void) {
    if (gHILogLines) return;
    gHILogLines = [NSMutableArray array];
    NSString *existing = CFBridgingRelease(CFPreferencesCopyAppValue(
        (__bridge CFStringRef)HI_KEY_LOG_TEXT, (__bridge CFStringRef)HI_PREFS_DOMAIN));
    if ([existing isKindOfClass:[NSString class]] && existing.length > 0) {
        NSArray<NSString *> *parts = [existing componentsSeparatedByString:@"\n"];
        for (NSString *line in parts) {
            if (line.length > 0) [gHILogLines addObject:line];
        }
    }
}

static void HIAppendLogToFiles(NSString *line) {
    NSData *data = [[line stringByAppendingString:@"\n"] dataUsingEncoding:NSUTF8StringEncoding];
    if (!data) return;
    for (NSString *path in HILogFilePaths()) {
        @try {
            NSFileHandle *handle = [NSFileHandle fileHandleForWritingAtPath:path];
            if (!handle) {
                [[NSFileManager defaultManager] createFileAtPath:path contents:nil attributes:nil];
                handle = [NSFileHandle fileHandleForWritingAtPath:path];
            }
            if (handle) {
                [handle seekToEndOfFile];
                [handle writeData:data];
                [handle closeFile];
                return; // ghi duoc 1 noi la du
            }
        } @catch (NSException *exception) {
            // Sandbox chan duong nay thi bo qua — kenh CFPreferences van con.
        }
    }
}

void HILog(NSString *format, ...) {
    va_list args;
    va_start(args, format);
    NSString *body = [[NSString alloc] initWithFormat:format arguments:args];
    va_end(args);

    static NSDateFormatter *formatter = nil;
    if (!formatter) {
        formatter = [[NSDateFormatter alloc] init];
        formatter.locale = [NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"];
        formatter.dateFormat = @"yyyy-MM-dd HH:mm:ss";
    }
    NSString *line = [NSString stringWithFormat:@"[%@] %@",
                      [formatter stringFromDate:[NSDate date]], body];

    @synchronized (HILogLock()) {
        HILoadLogLinesIfNeeded();
        [gHILogLines addObject:line];
        while (gHILogLines.count > 300) {
            [gHILogLines removeObjectAtIndex:0];
        }
        NSString *joined = [gHILogLines componentsJoinedByString:@"\n"];
        CFPreferencesSetAppValue((__bridge CFStringRef)HI_KEY_LOG_TEXT,
                                 (__bridge CFStringRef)joined,
                                 (__bridge CFStringRef)HI_PREFS_DOMAIN);
        CFPreferencesAppSynchronize((__bridge CFStringRef)HI_PREFS_DOMAIN);
    }
    HIAppendLogToFiles(line);
}

NSString *HIReadLogText(void) {
    NSString *fromPrefs = CFBridgingRelease(CFPreferencesCopyAppValue(
        (__bridge CFStringRef)HI_KEY_LOG_TEXT, (__bridge CFStringRef)HI_PREFS_DOMAIN));
    if ([fromPrefs isKindOfClass:[NSString class]] && fromPrefs.length > 0) {
        return fromPrefs;
    }
    for (NSString *path in HILogFilePaths()) {
        NSString *text = [NSString stringWithContentsOfFile:path
                                                   encoding:NSUTF8StringEncoding
                                                      error:nil];
        if (text.length > 0) return text;
    }
    return @"";
}

void HIClearLog(void) {
    @synchronized (HILogLock()) {
        gHILogLines = [NSMutableArray array];
        CFPreferencesSetAppValue((__bridge CFStringRef)HI_KEY_LOG_TEXT,
                                 (__bridge CFStringRef)@"",
                                 (__bridge CFStringRef)HI_PREFS_DOMAIN);
        CFPreferencesAppSynchronize((__bridge CFStringRef)HI_PREFS_DOMAIN);
    }
    for (NSString *path in HILogFilePaths()) {
        [[NSFileManager defaultManager] removeItemAtPath:path error:nil];
    }
}

#pragma mark - Prefs

NSDictionary<NSString *, id> * _Nullable HIReadPrefsDict(void) {
    for (NSString *path in HIPrefsFilePaths()) {
        NSData *data = [NSData dataWithContentsOfFile:path];
        if (!data) continue;
        id parsed = [NSPropertyListSerialization propertyListWithData:data
                                                                options:NSPropertyListImmutable
                                                                 format:nil
                                                                  error:nil];
        if ([parsed isKindOfClass:[NSDictionary class]]) {
            return (NSDictionary<NSString *, id> *)parsed;
        }
    }
    return nil;
}

BOOL HIPrefBool(NSString *key, BOOL fallback) {
    NSDictionary<NSString *, id> *dict = HIReadPrefsDict();
    id value = dict[key];
    if ([value isKindOfClass:[NSNumber class]]) {
        return [(NSNumber *)value boolValue];
    }
    // Du phong: CFPreferences (dung duoc phia Cai dat; phia Messenger
    // thu muc app rieng thuong rong nen chi la du phong cuoi)
    id cfValue = CFBridgingRelease(CFPreferencesCopyAppValue(
        (__bridge CFStringRef)key, (__bridge CFStringRef)HI_PREFS_DOMAIN));
    if ([cfValue isKindOfClass:[NSNumber class]]) {
        return [(NSNumber *)cfValue boolValue];
    }
    return fallback;
}
