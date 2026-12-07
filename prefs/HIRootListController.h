// HIRootListController.h — HideInstants 1.0.0
#import <UIKit/UIKit.h>
#import <Preferences/PSListController.h>
#import <Preferences/PSSpecifier.h>

@interface HIRootListController : PSListController
- (void)viewLogTapped:(id)sender;
- (void)shareLogTapped:(id)sender;
- (void)clearLogTapped:(id)sender;
- (void)respringTapped:(id)sender;
@end
