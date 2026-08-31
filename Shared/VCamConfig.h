#import <Foundation/Foundation.h>
#import <CoreFoundation/CoreFoundation.h>

FOUNDATION_EXPORT NSString * const VCamReplacementPathKey;
FOUNDATION_EXPORT NSString * const VCamEnabledKey;
FOUNDATION_EXPORT CFStringRef const VCamPreferencesChangedNotification;

FOUNDATION_EXPORT void VCamSetReplacementPath(NSString *path);
FOUNDATION_EXPORT NSString *VCamReplacementPath(void);
FOUNDATION_EXPORT BOOL VCamIsEnabled(void);
FOUNDATION_EXPORT void VCamSetEnabled(BOOL enabled);
FOUNDATION_EXPORT void VCamPostPreferencesChanged(void);
