# Roadmap and investigations

This page summarizes areas of possible future work. It is not a fixed release plan: priorities may change as development and testing reveal what is most useful.

## User experience

- Continue improving the default Brush configuration and login experience.
- Improve init logging to make startup and runtime issues easier to diagnose.
- Review the default MOTD and shell configuration.
- Consider adding commonly expected utilities that are not currently included in the base.
- Explore a recycle-bin feature and cloud-backup options.

## Package compatibility

- Expand testing across commonly used software and identify packages that need additional hooks.
- Continue testing development tools and command-line applications.
- Investigate compatibility issues where applications detect or assume a different Linux environment.
- Review how alternative shells interact with Kyanite's init and login flow.

## Platform support and stability

- Add update support for the kernel and boot files of the bootable images.
- Continue investigating QEMU startup and terminal handling.
- Test the rootfs on additional environments, such as udocker.
- Publish images that work directly with `proot-distro`.
- Continue testing the x86_64 environment and other host configurations.
- Explore kernel-related work and alternative boot or deployment approaches.

## Security and maintenance

- Review the files shipped in the root filesystem.
- Continue reviewing package-manager security behavior and repository version selection.
- Review the balance between static musl binaries and dynamically linked components.

## Size and dependencies

- Review the size and resource usage of bundled components such as Brush and uutils coreutils.
- Explore whether smaller alternatives or targeted optimizations would be worthwhile.

## Other ideas

Some ideas are exploratory and may not become part of Kyanite:

- Desktop: [KyaniteDesktop](https://github.com/StringManolo/KyaniteDesktop) is in development
- Additional kernel and device workflows
- A separate security-focused distribution built using Kyanite-related tooling

The project README describes the current user-facing capabilities. This page records areas under consideration, not promises or release commitments.
