# Security and release status

TACTORA runs as the signed-in user. The installer is per-user. There is no driver, service, scheduled task, keyboard hook, network listener, telemetry or updater. Sign-in startup is optional and uses a quoted command in the current user's Run key. Removal checks that the value matches this installation. Silent removal retains settings. Interactive removal asks before deleting known settings files.

Only digitizer touchpad Raw Input is registered. No suppression flags are requested. Buffer sizes, report counts and normalized coordinates are bounded. The app retains no raw contact history on disk. The separate diagnostic tools exercise descriptors in memory without injecting touch events into Windows.

## Boundaries

- The current account, settings directory and application files must be trusted. Local settings and backups are unencrypted and unsigned. Other programs running as the same user can modify them or send window messages. Keep portable files in a protected directory.
- Import accepts schema 1 and limits file size to 256 KiB and motion slots to 88. Imports discard local paths, application launches, system shortcuts, lock actions and custom chords. Review the remaining media and hardware controls before selecting an imported profile. The same filtering applies to export.
- User-selected application launches use a local EXE on a fixed drive with no imported arguments. TACTORA does not authenticate third-party executables. Select only trusted applications.
- Custom shortcuts and zoom require a matching foreground executable. Desktop, window switching and snipping chords are explicitly assignable OS actions. Foreground changes may race dispatch. Windows enforces [SendInput integrity limits](https://learn.microsoft.com/en-us/windows/win32/api/winuser/nf-winuser-sendinput). The app does not elevate to bypass them.
- External brightness control requires explicit DDC/CI selection and the monitor's advertised brightness capability. Verify each display using [Microsoft monitor guidance](https://learn.microsoft.com/en-us/windows/win32/api/highlevelmonitorconfigurationapi/nf-highlevelmonitorconfigurationapi-setmonitorbrightness).
- The runner limits subsequent DLL searches to its application directory and System32. Application files and preloaded dependencies remain part of the trust boundary.

The MPC-HC adapter checks the foreground window class and executable name before each direct, bounded WM_COMMAND. It sends only seek command numbers to that window and never launches a player, enables its web interface or injects a shortcut. These routing checks do not authenticate the publisher. A failed multi-jump may have already applied a partial seek. The volume adapter requests the standard shell volume command and verifies the endpoint. Dynamic Lighting requires OS permission and no vendor module is bundled.

## Distribution

The supplied app and installer are unsigned. SHA-256 helps detect file changes. Trust depends on obtaining the checksum list separately through an authenticated channel. Keep Windows security checks enabled. No project files were submitted to external scanning services.

The release script optionally uses a certificate thumbprint with [SignTool](https://learn.microsoft.com/en-us/windows/win32/seccrypto/signtool), SHA-256 and an RFC 3161 timestamp. This option has not been exercised. Before public distribution, verify publisher and license terms, review dependencies and signing credentials, test on clean machines and authenticate the release manifest. No independent penetration test or security certification has been performed.

Report defects privately to the project maintainer with version, Windows build, driver version and a minimal reproduction. Redact paths and personal settings first.
