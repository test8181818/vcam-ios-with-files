#import <AVFoundation/AVFoundation.h>
#import <CoreMedia/CoreMedia.h>
#import <objc/runtime.h>
#import <UIKit/UIKit.h>
#import <mach/mach.h>
#import "Shared/VCamConfig.h"

// The controller writes this key through CFPreferences/NSUserDefaults.
// Keep a harmless fallback so the tweak can boot with no configuration.
static NSString *const kFallbackMediaPath = @"/tmp/test.png";
static BOOL preferencesObserverInstalled = NO;
static NSString *replacementMediaPath(void) {
    NSString *configured = VCamReplacementPath();
    return configured.length ? configured : kFallbackMediaPath;
}

typedef enum {
    VCamModeNone = 0,
    VCamModeImage,
    VCamModeVideo
} VCamMode;

static VCamMode currentMode = VCamModeNone;
static CGImageRef replacementImage = NULL;
static NSMutableArray *videoFrames = NULL;
static NSUInteger currentFrameIndex = 0;
static CIContext *sharedCIContext = NULL;
static NSObject *vcamLock = nil;
static NSUInteger renderedFrameCount = 0;
static AVAssetReader *videoReader = nil;
static AVAssetReaderTrackOutput *videoOutput = nil;
static NSURL *videoURL = nil;
static dispatch_queue_t decoderQueue = nil;
static BOOL decoderStop = NO;
static const NSUInteger kVideoBufferCapacity = 8;

void loadReplacementMedia(void);

static void logMemoryCheckpoint(void) {
    mach_task_basic_info_data_t info = {0};
    mach_msg_type_number_t count = MACH_TASK_BASIC_INFO_COUNT;
    kern_return_t result = task_info(mach_task_self(), MACH_TASK_BASIC_INFO,
                                     (task_info_t)&info, &count);
    if (result == KERN_SUCCESS) {
        NSLog(@"[VCam] frames=%lu resident=%lluMB cached=%lu",
              (unsigned long)renderedFrameCount,
              (unsigned long long)(info.resident_size / (1024 * 1024)),
              (unsigned long)videoFrames.count);
    }
}

static void releaseReplacementMedia(void) {
    decoderStop = YES;
    if (decoderQueue != nil) {
        // The decoder only touches reader state on its own queue. Waiting here
        // makes reload and teardown deterministic instead of racing a frame.
        dispatch_sync(decoderQueue, ^{});
        decoderQueue = nil;
    }
    videoReader = nil;
    videoOutput = nil;
    videoURL = nil;
    if (videoFrames != nil) {
        for (id obj in videoFrames) {
            CVPixelBufferRef buffer = (__bridge CVPixelBufferRef)obj;
            if (buffer != NULL) {
                CVPixelBufferRelease(buffer);
            }
        }
        videoFrames = nil;
    }
    if (replacementImage != NULL) {
        CGImageRelease(replacementImage);
        replacementImage = NULL;
    }
    currentFrameIndex = 0;
    currentMode = VCamModeNone;
}

static void preferencesChanged(CFNotificationCenterRef center, void *observer,
                               CFStringRef name, const void *object,
                               CFDictionaryRef userInfo) {
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
        loadReplacementMedia();
    });
}

static void installPreferencesObserver(void) {
    if (preferencesObserverInstalled) {
        return;
    }
    CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), NULL,
                                    preferencesChanged, VCamPreferencesChangedNotification,
                                    NULL, CFNotificationSuspensionBehaviorDeliverImmediately);
    preferencesObserverInstalled = YES;
}

static AVAssetReader *newVideoReader(NSURL *url, AVAssetReaderTrackOutput **outOutput) {
    AVAsset *asset = [AVAsset assetWithURL:url];
    NSError *error = nil;
    AVAssetReader *reader = [[AVAssetReader alloc] initWithAsset:asset error:&error];
    if (reader == nil || error != nil) {
        return nil;
    }
    NSArray *tracks = [asset tracksWithMediaType:AVMediaTypeVideo];
    if (tracks.count == 0) {
        return nil;
    }
    NSDictionary *settings = @{(NSString *)kCVPixelBufferPixelFormatTypeKey: @(kCVPixelFormatType_32BGRA)};
    AVAssetReaderTrackOutput *output = [[AVAssetReaderTrackOutput alloc] initWithTrack:tracks[0]
                                                                            outputSettings:settings];
    output.alwaysCopiesSampleData = NO;
    if (![reader canAddOutput:output]) {
        return nil;
    }
    [reader addOutput:output];
    if (![reader startReading]) {
        return nil;
    }
    *outOutput = output;
    return reader;
}

static void startVideoDecoder(NSURL *url) {
    videoURL = [url copy];
    videoFrames = [[NSMutableArray alloc] initWithCapacity:kVideoBufferCapacity];
    decoderStop = NO;
    decoderQueue = dispatch_queue_create("com.vcam.decoder", DISPATCH_QUEUE_SERIAL);
    dispatch_async(decoderQueue, ^{
        while (!decoderStop) {
            @autoreleasepool {
                if (videoReader == nil || videoReader.status != AVAssetReaderStatusReading) {
                    videoOutput = nil;
                    AVAssetReaderTrackOutput *tmpOutput = nil;
videoReader = newVideoReader(videoURL, &tmpOutput);
videoOutput = tmpOutput;
                    if (videoReader == nil) {
                        [NSThread sleepForTimeInterval:0.25];
                        continue;
                    }
                }

                CMSampleBufferRef sample = [videoOutput copyNextSampleBuffer];
                if (sample == NULL) {
                    [videoReader cancelReading];
                    videoReader = nil;
                    videoOutput = nil;
                    continue;
                }

                CVPixelBufferRef pixelBuffer = CMSampleBufferGetImageBuffer(sample);
                if (pixelBuffer != NULL) {
                    CVPixelBufferRetain(pixelBuffer);
                    @synchronized(vcamLock) {
                        if (videoFrames.count >= kVideoBufferCapacity) {
                            CVPixelBufferRef old = (__bridge CVPixelBufferRef)videoFrames.firstObject;
                            [videoFrames removeObjectAtIndex:0];
                            if (old != NULL) {
                                CVPixelBufferRelease(old);
                            }
                        }
                        [videoFrames addObject:(__bridge id)pixelBuffer];
                        currentMode = VCamModeVideo;
                    }
                }
                CFRelease(sample);
            }
        }
    });
}

void loadReplacementMedia(void) {
    if (!vcamLock) {
        vcamLock = [[NSObject alloc] init];
    }

    installPreferencesObserver();

    if (!VCamIsEnabled()) {
        releaseReplacementMedia();
        return;
    }

    releaseReplacementMedia();

    NSString *mediaPath = replacementMediaPath();
    if (![[NSFileManager defaultManager] fileExistsAtPath:mediaPath]) {
        return;
    }

    NSString *extension = [[mediaPath pathExtension] lowercaseString];
    if ([extension isEqualToString:@"png"] || [extension isEqualToString:@"jpg"] || [extension isEqualToString:@"jpeg"]) {
        UIImage *image = [UIImage imageWithContentsOfFile:mediaPath];
        if (image && image.CGImage) {
            replacementImage = CGImageRetain(image.CGImage);
            currentMode = VCamModeImage;
        }
    }
    else if ([extension isEqualToString:@"mp4"] || [extension isEqualToString:@"mov"]) {
        NSURL *sourceURL = [NSURL fileURLWithPath:mediaPath];
        startVideoDecoder(sourceURL);
    }

    if (sharedCIContext == NULL) {
        sharedCIContext = [CIContext context];
    }
}

void drawReplacementOntoBuffer(CVPixelBufferRef targetBuffer) {
    @synchronized(vcamLock) {
        CIImage *replacementCIImage = nil;
        CVPixelBufferRef consumedVideoFrame = NULL;

        if (currentMode == VCamModeImage) {
            replacementCIImage = [CIImage imageWithCGImage:replacementImage];
        }
        else if (currentMode == VCamModeVideo) {
            if (videoFrames.count > 0) {
                consumedVideoFrame = (__bridge CVPixelBufferRef)videoFrames.firstObject;
                [videoFrames removeObjectAtIndex:0];
                replacementCIImage = [CIImage imageWithCVPixelBuffer:consumedVideoFrame];
            }
        }

        if (!replacementCIImage) {
            return;
        }

        CGFloat targetWidth = CVPixelBufferGetWidth(targetBuffer);
        CGFloat targetHeight = CVPixelBufferGetHeight(targetBuffer);
        CGRect replacementExtent = replacementCIImage.extent;

        CGFloat scaleX = targetWidth / replacementExtent.size.width;
        CGFloat scaleY = targetHeight / replacementExtent.size.height;
        CGFloat scale = MIN(scaleX, scaleY);

        CGAffineTransform transform = CGAffineTransformMakeScale(scale, scale);
        CIImage *scaledImage = [replacementCIImage imageByApplyingTransform:transform];
        
        CGRect scaledExtent = scaledImage.extent;
        CGFloat offsetX = (targetWidth - scaledExtent.size.width) / 2.0;
        CGFloat offsetY = (targetHeight - scaledExtent.size.height) / 2.0;        
        CGAffineTransform translationTransform = CGAffineTransformMakeTranslation(offsetX, offsetY);
        CIImage *finalImage = [scaledImage imageByApplyingTransform:translationTransform];

        if (sharedCIContext) {
            [sharedCIContext render:finalImage toCVPixelBuffer:targetBuffer];
            renderedFrameCount++;
            if ((renderedFrameCount % 300) == 0) {
                logMemoryCheckpoint();
            }
        }
        if (consumedVideoFrame != NULL) {
            CVPixelBufferRelease(consumedVideoFrame);
        }
    }
}
