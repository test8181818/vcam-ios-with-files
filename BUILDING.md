# Build notes

Windows is used for source work and Frida validation. Final iOS binaries require an Apple toolchain and iOS SDK; this repository includes a GitHub Actions workflow that builds rootful, rootless and roothide packages on macOS.

The workflow intentionally does not download unofficial SDKs. Run it from a repository fork or push the project to a private repository.
