# Acceptance checklist

- [ ] Matching package profile installed on the target jailbreak.
- [ ] `vcam` is loaded in `mediaserverd`.
- [ ] `vcamui` is loaded in SpringBoard.
- [ ] `test-assets/vcam-grid.png` is copied to the device and configured as `VCamReplacementPath`.
- [ ] `VCamEnabled` toggles output without restarting the client app.
- [ ] A camera client receives the test pattern.
- [ ] A second media source can be selected and hot-reloaded.
- [ ] Ten-minute run shows bounded resident memory in `[VCam]` logs.
- [ ] Foreground/background and client switching do not crash `mediaserverd`.
- [ ] The same checks are repeated for each supported profile and iOS version.
