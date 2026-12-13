#import "VCamConfig.h"

NSString * const VCamReplacementPathKey = @"VCamReplacementPath";
NSString * const VCamEnabledKey = @"VCamEnabled";
CFStringRef const VCamPreferencesChangedNotification = CFSTR("com.vcam.preferences.changed");

static NSString * const kVCamConfigDir = @"/var/tmp/VCam";
static NSString * const kVCamConfigPlist = @"/var/tmp/VCam/config.plist";

static NSMutableDictionary *VCamLoadDict(void) {
    NSDictionary *dict = [NSDictionary dictionaryWithContentsOfFile:kVCamConfigPlist];
    return dict ? [dict mutableCopy] : [NSMutableDictionary dictionary];
}

static void VCamSaveDict(NSDictionary *dict) {
    NSFileManager *fm = [NSFileManager defaultManager];
    [fm createDirectoryAtPath:kVCamConfigDir withIntermediateDirectories:YES attributes:@{NSFilePosixPermissions: @0777} error:nil];
    [dict writeToFile:kVCamConfigPlist atomically:YES];
    [fm setAttributes:@{NSFilePosixPermissions: @0666} ofItemAtPath:kVCamConfigPlist error:nil];
}

void VCamPostPreferencesChanged(void) {
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
        VCamPreferencesChangedNotification, NULL, NULL, true);
}

void VCamSetReplacementPath(NSString *path) {
    NSMutableDictionary *dict = VCamLoadDict();
    if (path.length) {
        dict[VCamReplacementPathKey] = path;
    } else {
        [dict removeObjectForKey:VCamReplacementPathKey];
    }
    VCamSaveDict(dict);
    VCamPostPreferencesChanged();
}

NSString *VCamReplacementPath(void) {
    return VCamLoadDict()[VCamReplacementPathKey];
}

BOOL VCamIsEnabled(void) {
    NSNumber *val = VCamLoadDict()[VCamEnabledKey];
    return val != nil ? [val boolValue] : YES;
}

void VCamSetEnabled(BOOL enabled) {
    NSMutableDictionary *dict = VCamLoadDict();
    dict[VCamEnabledKey] = @(enabled);
    VCamSaveDict(dict);
    VCamPostPreferencesChanged();
}


