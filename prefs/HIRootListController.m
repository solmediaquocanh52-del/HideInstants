// HIRootListController.m — HideInstants 1.0.1
// Trang Cai dat cua HideInstants: cong tac + xem/xoa/xuat nhat ky + respring.
// Trang log la UIViewController thuan nen mo bang PSButtonCell + action
// day tay qua navigationController (bai hoc DailyWallpaperPro so 53:
// PSLinkCell + detail tro class khong phai PSListController/PSViewController
// thi bam khong mo duoc trang).
#import "HIRootListController.h"
#import "../HIShared.h"
#import <spawn.h>

extern char **environ;

@implementation HIRootListController

- (NSArray *)specifiers {
    if (!_specifiers) {
        _specifiers = [self loadSpecifiersFromPlistName:@"Root" target:self];
    }
    return _specifiers;
}

#pragma mark - Nhat ky

- (void)viewLogTapped:(id)sender {
    NSString *text = HIReadLogText();
    if (text.length == 0) {
        text = @"(Chưa có nhật ký. Mở Messenger một lúc rồi quay lại xem — tweak ghi log khi nạp và khi ẩn được chồng ảnh.)";
    }
    UIViewController *page = [[UIViewController alloc] init];
    page.title = @"Nhật ký HideInstants";
    UITextView *textView = [[UITextView alloc] initWithFrame:page.view.bounds];
    textView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    textView.editable = NO;
    textView.font = [UIFont fontWithName:@"Menlo" size:11.0] ?: [UIFont systemFontOfSize:11.0];
    textView.text = text;
    [page.view addSubview:textView];
    [self.navigationController pushViewController:page animated:YES];
}

- (void)shareLogTapped:(id)sender {
    NSString *text = HIReadLogText();
    if (text.length == 0) {
        text = @"HideInstants: chưa có nhật ký.";
    }
    UIActivityViewController *share = [[UIActivityViewController alloc]
        initWithActivityItems:@[text] applicationActivities:nil];
    [self presentViewController:share animated:YES completion:nil];
}

- (void)clearLogTapped:(id)sender {
    UIAlertController *alert = [UIAlertController
        alertControllerWithTitle:@"Xoá nhật ký"
                         message:@"Nhật ký chỉ là dữ liệu chẩn đoán, xoá không ảnh hưởng cài đặt hay Messenger."
                  preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Huỷ" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Xoá" style:UIAlertActionStyleDestructive
        handler:^(UIAlertAction *action) {
            (void)action;
            HIClearLog();
        }]];
    [self presentViewController:alert animated:YES completion:nil];
}

#pragma mark - Respring

- (void)respringTapped:(id)sender {
    NSArray<NSString *> *candidates = @[@"/var/jb/usr/bin/sbreload", @"/usr/bin/sbreload"];
    for (NSString *path in candidates) {
        if ([[NSFileManager defaultManager] fileExistsAtPath:path]) {
            const char *argv[] = { [path fileSystemRepresentation], NULL };
            pid_t pid = 0;
            posix_spawn(&pid, [path fileSystemRepresentation], NULL, NULL,
                        (char *const *)argv, environ);
            return;
        }
    }
    UIAlertController *alert = [UIAlertController
        alertControllerWithTitle:@"HideInstants"
                         message:@"Không tìm thấy sbreload — hãy respring bằng công cụ jailbreak của anh."
                  preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

@end
