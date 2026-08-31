#import "VCamConfig.h"

NSString * const VCamReplacementPathKey = @"VCamReplacementPath";
NSString * const VCamEnabledKey = @"VCamEnabled";
CFStringRef const VCamPreferencesChangedNotification = CFSTR("com.vcam.preferences.changed");

void VCamPostPreferencesChanged(void) {
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
        VCamPreferencesChangedNotification, NULL, NULL, true);
}

void VCamSetReplacementPath(NSString *path) {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    if (path.length) {
        [defaults setObject:path forKey:VCamReplacementPathKey];
    } else {
        [defaults removeObjectForKey:VCamReplacementPathKey];
    }
    [defaults synchronize];
    VCamPostPreferencesChanged();
}

NSString *VCamReplacementPath(void) {
    return [[NSUserDefaults standardUserDefaults] stringForKey:VCamReplacementPathKey];
}

BOOL VCamIsEnabled(void) {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    return [defaults objectForKey:VCamEnabledKey] ? [defaults boolForKey:VCamEnabledKey] : YES;
}

void VCamSetEnabled(BOOL enabled) {
    NSUserDefaults *defaults = [NSUserDefaults standardUserDefaults];
    [defaults setBool:enabled forKey:VCamEnabledKey];
    [defaults synchronize];
    VCamPostPreferencesChanged();
}
