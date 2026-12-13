#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>
#import "Shared/VCamConfig.h"

@interface VCamPanelController : UIViewController <UIDocumentPickerDelegate>
@end

static UIWindow *vcamPanelWindow;
static UILabel *vcamStatusLabel;

@implementation VCamPanelController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithWhite:0.08 alpha:0.94];
    self.view.layer.cornerRadius = 16.0;
    self.view.layer.masksToBounds = YES;

    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(16, 10, 220, 28)];
    title.text = @"VCam 控制面板";
    title.textColor = UIColor.whiteColor;
    title.font = [UIFont boldSystemFontOfSize:17];
    [self.view addSubview:title];

    UIButton *close = [UIButton buttonWithType:UIButtonTypeSystem];
    close.frame = CGRectMake(214, 8, 30, 30);
    [close setTitle:@"×" forState:UIControlStateNormal];
    close.titleLabel.font = [UIFont boldSystemFontOfSize:22];
    [close addTarget:self action:@selector(closePanel:) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:close];

    UIButton *toggle = [UIButton buttonWithType:UIButtonTypeSystem];
    toggle.frame = CGRectMake(16, 48, 220, 38);
    [toggle setTitle:@"切换虚拟相机" forState:UIControlStateNormal];
    [toggle addTarget:self action:@selector(toggleCamera:) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:toggle];

    UIButton *choose = [UIButton buttonWithType:UIButtonTypeSystem];
    choose.frame = CGRectMake(16, 92, 220, 38);
    [choose setTitle:@"选择视频/图片" forState:UIControlStateNormal];
    [choose addTarget:self action:@selector(chooseMedia:) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:choose];

    vcamStatusLabel = [[UILabel alloc] initWithFrame:CGRectMake(16, 136, 220, 42)];
    vcamStatusLabel.numberOfLines = 2;
    vcamStatusLabel.font = [UIFont systemFontOfSize:12];
    vcamStatusLabel.textColor = UIColor.lightGrayColor;
    [self.view addSubview:vcamStatusLabel];
    [self refreshStatus];
}

- (void)refreshStatus {
    NSString *path = VCamReplacementPath();
    vcamStatusLabel.text = [NSString stringWithFormat:@"状态: %@\n媒体: %@",
                            VCamIsEnabled() ? @"开启" : @"关闭",
                            path.lastPathComponent.length ? path.lastPathComponent : @"未设置"];
}

- (void)toggleCamera:(UIButton *)sender {
    VCamSetEnabled(!VCamIsEnabled());
    [self refreshStatus];
}

- (void)closePanel:(UIButton *)sender {
    vcamPanelWindow.hidden = YES;
}

- (void)chooseMedia:(UIButton *)sender {
    NSArray *types = @[UTTypeImage.identifier, UTTypeMovie.identifier];
    UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] initWithDocumentTypes:types
                                                                                                       inMode:UIDocumentPickerModeOpen];
    picker.delegate = self;
    picker.allowsMultipleSelection = NO;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls {
    NSURL *url = urls.firstObject;
    if (url != nil) {
        BOOL scoped = [url startAccessingSecurityScopedResource];
        NSString *dir = @"/var/tmp/VCam";
        NSString *destination = [dir stringByAppendingPathComponent:url.lastPathComponent];
        NSFileManager *fm = [NSFileManager defaultManager];
        [fm createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
        [fm setAttributes:@{NSFilePosixPermissions: @0755} ofItemAtPath:dir error:nil];
        NSError *error = nil;
        [fm removeItemAtPath:destination error:nil];
        BOOL copied = [fm copyItemAtURL:url toURL:[NSURL fileURLWithPath:destination] error:&error];
        if (scoped) [url stopAccessingSecurityScopedResource];
        if (copied) {
            // mediaserverd must be able to read the shared copy even though
            // the picker handed the file to SpringBoard under a scoped URL.
            [fm setAttributes:@{NSFilePosixPermissions: @0644} ofItemAtPath:destination error:nil];
            VCamSetReplacementPath(destination);
            [self refreshStatus];
        }
    }
}
@end

static void ensureVCamWindow(void) {
    if (vcamPanelWindow != nil) return;
    UIWindowScene *activeScene = nil;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if ([scene isKindOfClass:[UIWindowScene class]] &&
            scene.activationState == UISceneActivationStateForegroundActive) {
            activeScene = (UIWindowScene *)scene;
            break;
        }
    }
    if (!activeScene) {
        for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
            if ([scene isKindOfClass:[UIWindowScene class]]) {
                activeScene = (UIWindowScene *)scene;
                break;
            }
        }
    }
    if (!activeScene) return;

    vcamPanelWindow = [[UIWindow alloc] initWithWindowScene:activeScene];
    vcamPanelWindow.frame = CGRectMake(24, 60, 252, 190);
    vcamPanelWindow.windowLevel = UIWindowLevelStatusBar + 100;
    vcamPanelWindow.rootViewController = [VCamPanelController new];
    vcamPanelWindow.backgroundColor = UIColor.clearColor;
    vcamPanelWindow.hidden = YES;
}

static void toggleVCamWindow(void) {
    ensureVCamWindow();
    if (vcamPanelWindow != nil) {
        vcamPanelWindow.hidden = !vcamPanelWindow.hidden;
        if (!vcamPanelWindow.hidden) {
            [vcamPanelWindow makeKeyAndVisible];
        }
    }
}

%hook SpringBoard
- (void)applicationDidFinishLaunching:(id)application {
    %orig;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        ensureVCamWindow();
        UITapGestureRecognizer *tap = [[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(vcam_handleThreeFingerTap:)];
        tap.numberOfTouchesRequired = 3;
        tap.cancelsTouchesInView = NO;
        for (UIWindow *win in UIApplication.sharedApplication.windows) {
            [win addGestureRecognizer:tap];
            break;
        }
    });
}

%new
- (void)vcam_handleThreeFingerTap:(UITapGestureRecognizer *)gesture {
    if (gesture.state == UIGestureRecognizerStateRecognized) {
        toggleVCamWindow();
    }
}
%end

%hook UIWindow
- (void)motionEnded:(UIEventSubtype)motion withEvent:(UIEvent *)event {
    %orig;
    if (motion == UIEventSubtypeMotionShake) {
        dispatch_async(dispatch_get_main_queue(), ^{
            toggleVCamWindow();
        });
    }
}
%end
