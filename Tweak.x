// Tweak.x — HideInstants 1.0.0 (com.anhdang.hideinstants)
// An chong anh Instants noi o goc phai man hinh danh sach chat Messenger.
//
// Ban 1.0.0 la ban "vua an vua soi": chua biet ten class that cua chong anh
// (tinh nang Meta moi day sang Messenger 11/2026) nen tweak quet cay view
// theo 3 tang bang chung:
//   Tang A (manh nhat): ten class / nhan tro cap chua "instant" -> an.
//   Tang B (hinh hoc): view nho o nua duoi, mep phai bi cat khoi man hinh
//     hoac sat mep phai, ben trong co anh -> dung bong dang cai tab lo ra
//     trong anh chup cua nguoi dung -> an.
//   Tang C (ung vien): khop gan dung nhung chua chac -> chi ghi log ten
//     class (1 lan/lop); bat "Che do manh" trong Cai dat thi an luon.
// Moi lan an deu ghi log ten class that -> ban sau chot cung theo class,
// het phai mo. Tweak chi an view hien thi, khong dung du lieu chat.
#import <UIKit/UIKit.h>
#import <CoreFoundation/CoreFoundation.h>
#import "HIShared.h"

static BOOL gEnabled = YES;
static BOOL gDebugLog = YES;
static BOOL gAggressive = NO;
static BOOL gFirstScanLogged = NO;
static long gScanCount = 0;
static long gHideTotal = 0;
static NSMutableSet<NSString *> *gLoggedHideClasses = nil;
static NSMutableSet<NSString *> *gLoggedCandidateClasses = nil;
static NSHashTable<UIView *> *gHiddenViews = nil;

static void HIRefreshPrefs(void);
static void HIScanAll(void);

#pragma mark - Tien ich

static void HIEnsureGlobals(void) {
    if (!gLoggedHideClasses) gLoggedHideClasses = [NSMutableSet set];
    if (!gLoggedCandidateClasses) gLoggedCandidateClasses = [NSMutableSet set];
    if (!gHiddenViews) gHiddenViews = [NSHashTable weakObjectsHashTable];
}

static void HIRefreshPrefs(void) {
    HIEnsureGlobals();
    gEnabled = HIPrefBool(HI_KEY_ENABLED, YES);
    gDebugLog = HIPrefBool(HI_KEY_DEBUG_LOG, YES);
    gAggressive = HIPrefBool(HI_KEY_AGGRESSIVE, NO);
}

// Lay danh sach cua so khong dung property windows da deprecated cua
// UIApplication — di qua UIWindowScene, du phong bang KVC nhu bai hoc
// so 3 trong AGENTS.md.
static NSArray<UIWindow *> *HIAllWindows(void) {
    NSMutableArray<UIWindow *> *windows = [NSMutableArray array];
    UIApplication *app = [UIApplication sharedApplication];
    if ([app respondsToSelector:@selector(connectedScenes)]) {
        for (UIScene *scene in app.connectedScenes) {
            if ([scene isKindOfClass:[UIWindowScene class]]) {
                [windows addObjectsFromArray:((UIWindowScene *)scene).windows];
            }
        }
    }
    if (windows.count == 0) {
        id fallback = nil;
        @try {
            fallback = [app valueForKey:@"windows"];
        } @catch (NSException *exception) {
            fallback = nil;
        }
        if ([fallback isKindOfClass:[NSArray class]]) {
            for (id w in (NSArray *)fallback) {
                if ([w isKindOfClass:[UIWindow class]]) [windows addObject:(UIWindow *)w];
            }
        }
    }
    return windows;
}

// View (hoac hau due toi 5 lop, toi da 48 nut) co chua anh that khong:
// UIImageView co anh, hoac layer co contents (anh ve truc tiep).
static BOOL HIViewHasImageContent(UIView *root) {
    if ([root isKindOfClass:[UIImageView class]] &&
        ((UIImageView *)root).image != nil) {
        return YES;
    }
    if (root.layer.contents != nil) return YES;
    NSMutableArray<UIView *> *stack = [NSMutableArray array];
    NSMutableArray<NSNumber *> *depths = [NSMutableArray array];
    for (UIView *sub in root.subviews) {
        [stack addObject:sub];
        [depths addObject:@1];
    }
    NSUInteger visited = 0;
    while (stack.count > 0 && visited < 48) {
        UIView *view = stack.lastObject;
        NSNumber *depthNum = depths.lastObject;
        [stack removeLastObject];
        [depths removeLastObject];
        visited++;
        if ([view isKindOfClass:[UIImageView class]] &&
            ((UIImageView *)view).image != nil) {
            return YES;
        }
        if (view.layer.contents != nil) return YES;
        NSInteger depth = [depthNum integerValue];
        if (depth < 5) {
            for (UIView *sub in view.subviews) {
                [stack addObject:sub];
                [depths addObject:@(depth + 1)];
            }
        }
    }
    return NO;
}

static BOOL HIClassExcluded(NSString *lowerClassName) {
    static NSArray<NSString *> *needles = nil;
    if (!needles) {
        needles = @[@"keyboard", @"tabbar", @"navigationbar", @"textfield",
                    @"textview", @"input", @"toolbar", @"searchbar",
                    @"alert", @"actionsheet"];
    }
    for (NSString *needle in needles) {
        if ([lowerClassName containsString:needle]) return YES;
    }
    return NO;
}

static void HIHideView(UIView *target, NSString *tier, NSString *reason) {
    if (!target || target.hidden) return;
    target.hidden = YES;
    [gHiddenViews addObject:target];
    gHideTotal++;
    NSString *cls = NSStringFromClass([target class]);
    if (gDebugLog && ![gLoggedHideClasses containsObject:cls]) {
        [gLoggedHideClasses addObject:cls];
        HILog(@"HideInstants %@: DA AN (%@) class=%@ khung=%@ — %@",
              HI_VERSION, tier, cls,
              NSStringFromCGRect(target.frame), reason);
    }
}

static void HIRestoreHiddenViews(void) {
    if (gHiddenViews.count == 0) return;
    NSArray<UIView *> *views = [gHiddenViews allObjects];
    for (UIView *view in views) {
        view.hidden = NO;
    }
    [gHiddenViews removeAllObjects];
    if (gDebugLog) {
        HILog(@"HideInstants %@: da hien lai %lu view (tweak tat)",
              HI_VERSION, (unsigned long)views.count);
    }
}

// Leo len view cha gan nhat ma khung van nho gon — an ca cum chong anh
// thay vi chi an 1 manh la ben trong no.
static UIView *HIClimbToPileContainer(UIView *view, UIWindow *window) {
    UIView *target = view;
    for (int i = 0; i < 3; i++) {
        UIView *parent = target.superview;
        if (!parent || parent == window) break;
        CGFloat parentArea = parent.bounds.size.width * parent.bounds.size.height;
        CGFloat targetArea = target.bounds.size.width * target.bounds.size.height;
        if (targetArea <= 0) break;
        if (parentArea > targetArea * 6.0) break;
        if (parent.bounds.size.width > window.bounds.size.width * 0.6) break;
        if (parent.bounds.size.height > 220.0) break;
        target = parent;
    }
    return target;
}

#pragma mark - Danh gia 1 view

// Tra ve YES neu view nay (hoac cum cua no) vua bi an — bo qua cay con.
static BOOL HIEvaluateView(UIView *view, UIWindow *window, CGRect windowBounds) {
    NSString *cls = NSStringFromClass([view class]);
    NSString *lowerCls = [cls lowercaseString];

    // Tang A: ten class / nhan tro cap chua "instant"
    NSString *label = view.accessibilityLabel;
    BOOL nameHit = [lowerCls containsString:@"instant"] ||
        (label != nil && [[label lowercaseString] containsString:@"instant"]);
    if (nameHit) {
        UIView *target = HIClimbToPileContainer(view, window);
        HIHideView(target, @"A-ten-class", @"ten class/nhan chua 'instant'");
        return YES;
    }

    // Cac tang hinh hoc can khung trong toa do cua so
    if (view.bounds.size.width <= 0 || view.bounds.size.height <= 0) return NO;
    CGRect frame = [view convertRect:view.bounds toView:window];
    CGFloat winW = windowBounds.size.width;
    CGFloat winH = windowBounds.size.height;
    CGFloat w = frame.size.width;
    CGFloat h = frame.size.height;
    CGFloat right = CGRectGetMaxX(frame);
    CGFloat cx = CGRectGetMidX(frame);
    CGFloat cy = CGRectGetMidY(frame);

    BOOL sizeOK = (w >= 20.0 && w <= 150.0 && h >= 20.0 && h <= 150.0);
    if (!sizeOK) return NO;
    if ([view isKindOfClass:[UITableViewCell class]] ||
        [view isKindOfClass:[UICollectionViewCell class]]) {
        return NO;
    }
    if (HIClassExcluded(lowerCls)) return NO;

    BOOL lowerOK = (cy >= winH * 0.45);
    BOOL clipped = (right > winW + 3.0);
    BOOL flush = (right >= winW - 1.0 && right <= winW + 3.0);

    // Tang B: bong dang tab lo ra o mep phai + co anh ben trong
    if (lowerOK && (clipped || flush) && HIViewHasImageContent(view)) {
        HIHideView(view, @"B-hinh-hoc",
                   [NSString stringWithFormat:@"mep phai %@ man hinh, co anh",
                    clipped ? @"bi cat khoi" : @"sat mep"]);
        return YES;
    }

    // Tang C: ung vien gan dung (goc phai duoi, co anh) — log hoac an manh
    BOOL candidate = (cx >= winW * 0.70 && cy >= winH * 0.55 &&
                      right >= winW - 34.0 && HIViewHasImageContent(view));
    if (candidate) {
        if (gAggressive) {
            HIHideView(view, @"C-manh", @"ung vien goc phai duoi, che do manh");
            return YES;
        }
        if (gDebugLog && ![gLoggedCandidateClasses containsObject:cls]) {
            [gLoggedCandidateClasses addObject:cls];
            HILog(@"HideInstants %@: ung vien (chua an) class=%@ khung-cua-so=%@",
                  HI_VERSION, cls, NSStringFromCGRect(frame));
        }
    }
    return NO;
}

#pragma mark - Quet

static void HIScanWindow(UIWindow *window) {
    CGRect windowBounds = window.bounds;
    NSMutableArray<UIView *> *queue = [NSMutableArray array];
    for (UIView *sub in window.subviews) [queue addObject:sub];
    NSUInteger index = 0;
    NSUInteger visited = 0;
    while (index < queue.count && visited < 8000) {
        UIView *view = queue[index];
        index++;
        visited++;
        if (view.hidden && [gHiddenViews containsObject:view]) {
            continue; // view minh da an: bo qua ca cay con cua no
        }
        BOOL hid = HIEvaluateView(view, window, windowBounds);
        if (!hid) {
            for (UIView *sub in view.subviews) [queue addObject:sub];
        }
    }
}

static void HIScanAll(void) {
    HIRefreshPrefs();
    if (!gEnabled) {
        HIRestoreHiddenViews();
        if (!gFirstScanLogged) {
            gFirstScanLogged = YES;
            if (gDebugLog) {
                HILog(@"HideInstants %@: quet dau tien — cong tac dang TAT, tweak khong an gi",
                      HI_VERSION);
            }
        }
        return;
    }
    NSArray<UIWindow *> *windows = HIAllWindows();
    for (UIWindow *window in windows) {
        HIScanWindow(window);
    }
    gScanCount++;
    if (!gFirstScanLogged) {
        gFirstScanLogged = YES;
        if (gDebugLog) {
            HILog(@"HideInstants %@: quet dau tien xong — %lu cua so, da an tong %ld view",
                  HI_VERSION, (unsigned long)windows.count, gHideTotal);
        }
    } else if (gDebugLog && (gScanCount % 100) == 0) {
        HILog(@"HideInstants %@: da quet %ld vong, an tong %ld view",
              HI_VERSION, gScanCount, gHideTotal);
    }
}

#pragma mark - Khoi dong

static void HIPrefsChangedCallback(CFNotificationCenterRef center, void *observer,
                                   CFStringRef name, const void *object,
                                   CFDictionaryRef userInfo) {
    dispatch_async(dispatch_get_main_queue(), ^{
        HIRefreshPrefs();
        HIScanAll();
    });
}

static id gActiveObserver = nil;

static void HIStart(void) {
    HIRefreshPrefs();
    HILog(@"HideInstants %@: da nap trong Messenger — enabled=%d debug=%d aggressive=%d",
          HI_VERSION, gEnabled, gDebugLog, gAggressive);
    HIScanAll();
    [NSTimer scheduledTimerWithTimeInterval:1.2 repeats:YES
        block:^(NSTimer *timer) {
            (void)timer;
            HIScanAll();
        }];
    gActiveObserver = [[NSNotificationCenter defaultCenter]
        addObserverForName:UIApplicationDidBecomeActiveNotification
                    object:nil
                     queue:[NSOperationQueue mainQueue]
                usingBlock:^(NSNotification *note) {
            (void)note;
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.6 * NSEC_PER_SEC)),
                           dispatch_get_main_queue(), ^{
                HIScanAll();
            });
        }];
}

%ctor {
    @autoreleasepool {
        NSString *bundleID = [[NSBundle mainBundle] bundleIdentifier];
        if (![bundleID isEqualToString:@"com.facebook.Messenger"]) return;
        CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),
                                        NULL,
                                        HIPrefsChangedCallback,
                                        HI_PREFS_CHANGED_NOTIFICATION,
                                        NULL,
                                        CFNotificationSuspensionBehaviorDeliverImmediately);
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{
            HIStart();
        });
    }
}
