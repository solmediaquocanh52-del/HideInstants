// HIShared.h — HideInstants 1.0.0 (com.anhdang.hideinstants)
// Khai bao dung chung giua tweak (Messenger) va prefs bundle (Cai dat).
#import <Foundation/Foundation.h>
#import <CoreFoundation/CoreFoundation.h>

NS_ASSUME_NONNULL_BEGIN

#define HI_VERSION @"1.0.0"
#define HI_PREFS_DOMAIN @"com.anhdang.hideinstants"
#define HI_PREFS_CHANGED_NOTIFICATION CFSTR("com.anhdang.hideinstants/prefsChanged")

// Khoa prefs (khop 1-1 voi Root.plist — ra cheo truoc khi giao)
#define HI_KEY_ENABLED @"enabled"
#define HI_KEY_AGGRESSIVE @"aggressiveMode"
#define HI_KEY_DEBUG_LOG @"debugLog"
// Khoa noi bo: noi dung nhat ky luu qua cfprefsd (kenh ClownEdit da chung minh
// trong sandbox cua Messenger, noi ghi file truc tiep bi chan)
#define HI_KEY_LOG_TEXT @"logText"

// Ghi 1 dong nhat ky: RAM + kenh CFPreferences + file du phong.
// Chi goi cho su kien quan trong / lan dau — moi loi goi deu dong bo hoa
// qua cfprefsd nen khong duoc goi theo kieu xoi xa.
void HILog(NSString *format, ...) NS_FORMAT_FUNCTION(1, 2);
// Doc toan bo nhat ky (kenh CFPreferences truoc, file du phong sau).
NSString *HIReadLogText(void);
// Xoa sach nhat ky o moi kenh.
void HIClearLog(void);

// Doc prefs thang tu file plist o cac duong dan jailbreak (rootless/rootful).
// KHONG dung CFPreferences phia tweak: Messenger chay trong sandbox,
// CFPreferences trong tien trinh app doc thu muc rieng cua app (rong),
// bai hoc ClownEdit 1.0.5. Phia prefs doc cung bang duong nay cho nhat quan.
NSDictionary<NSString *, id> * _Nullable HIReadPrefsDict(void);
BOOL HIPrefBool(NSString *key, BOOL fallback);

NS_ASSUME_NONNULL_END
