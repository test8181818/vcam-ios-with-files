from pathlib import Path
import re, sys

root = Path(__file__).resolve().parents[1]
errors=[]
def need(condition, message):
    if not condition: errors.append(message)

for profile, arch in [('rootful','iphoneos-arm'),('rootless','iphoneos-arm64'),('roothide','iphoneos-arm64e')]:
    p=root/f'control.{profile}'
    need(p.exists(), f'missing {p.name}')
    if p.exists():
        text=p.read_text(encoding='utf-8')
        need(f'Architecture: {arch}' in text, f'{p.name}: wrong architecture')
        need('Package: com.seagull.vcam' in text, f'{p.name}: wrong package id')

plist=(root/'vcam.plist').read_text(encoding='utf-8')
ui=(root/'vcamui.plist').read_text(encoding='utf-8')
need('mediaserverd' in plist, 'vcam.plist does not target mediaserverd')
need('com.apple.springboard' in ui, 'vcamui.plist does not target SpringBoard')

src=(root/'image_utils.m').read_text(encoding='utf-8')
need('kVideoBufferCapacity = 8' in src, 'video buffer is not bounded to the expected capacity')
need('CVPixelBufferRelease' in src, 'pixel-buffer release path missing')
need('CFNotificationCenterAddObserver' in src, 'preferences observer missing')
need('VCamIsEnabled' in src, 'enable switch missing')

ui_src=(root/'SpringBoardHook.xm').read_text(encoding='utf-8')
need('UIDocumentPickerViewController' in ui_src, 'media picker missing')
need('UIEventSubtypeMotionShake' in ui_src, 'panel toggle gesture missing')
need('VCamSetReplacementPath' in ui_src, 'UI does not update shared configuration')

if errors:
    print('\n'.join('ERROR: '+e for e in errors)); sys.exit(1)
print('VCam source/package validation: PASS')
print('profiles: rootful, rootless, roothide')
print('invariants: bounded buffer, release paths, hot reload, SpringBoard control')
