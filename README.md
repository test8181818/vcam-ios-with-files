# Seagull VCam

Clean-room virtual camera prototype for research on jailbroken iOS devices. It is not derived from the encrypted CameraHook or W2 Pro binaries.

## Current features

- `mediaserverd` video-source hook based on the public vcam-ios POC.
- Local PNG/JPEG/MP4/MOV source.
- Bounded eight-frame decoder buffer with looped playback.
- Preferences-driven source path and enable switch.
- Darwin notification hot reload.
- Minimal SpringBoard panel, hidden by default and toggled by shake.
- rootful, rootless and roothide package profiles.

## Configuration contract

- Key: `VCamReplacementPath`
- Key: `VCamEnabled` (defaults to `true`)
- Notification: `com.vcam.preferences.changed`
- Shared media directory: `/var/tmp/VCam`

## Build

On macOS with Theos:

```sh
make package PROFILE=rootful FINALPACKAGE=1 _THEOS_DEB_PACKAGE_CONTROL_PATH=control.rootful
make package PROFILE=rootless FINALPACKAGE=1 _THEOS_DEB_PACKAGE_CONTROL_PATH=control.rootless
make package PROFILE=roothide FINALPACKAGE=1 _THEOS_DEB_PACKAGE_CONTROL_PATH=control.roothide
```

The same matrix is available through `.github/workflows/build.yml`.

## Device test checklist

1. Install the matching package and respring/restart `mediaserverd`.
2. Confirm the target process has `vcam` loaded.
3. Open a known AVFoundation camera client.
4. Set a local image first, then a short MP4.
5. Toggle the source and enable state from the SpringBoard panel.
6. Run for 10 minutes and compare `[VCam]` resident-memory checkpoints.
7. Test foreground/background transitions and camera-client switching.
