# Release Checklist

dwm-titus for Ubuntu & Debian publishes a source archive only. Upstream's
Fedora installer ISOs, Kickstarts and compressed images are not part of this
port; their procedures remain in the upstream
[dwm-titus repository](https://github.com/ChrisTitusTech/dwm-titus).

Release artifacts are generated from the release build configuration. Do not
use `make native` for published binaries.

1. Update `VERSION` in `config.mk` and move the applicable `CHANGELOG.md`
   entries from Unreleased into that version.
2. Commit and push the release source. The helper refuses dirty worktrees,
   version mismatches, and commits that are unavailable on GitHub.
3. Run `scripts/run-tests` (the aggregate `make check`) on a clean Debian 13
   VM and a clean Ubuntu 26.04 VM, or with `scripts/run-tests-podman` and
   `DWM_TEST_DISTRO=debian-13` / `DWM_TEST_DISTRO=ubuntu-26.04`.
4. Run `scripts/run-tests make check-xvfb-runtime check-monitor-tags` in isolated X11.
5. Run `scripts/run-tests make check-ubuntu-packages check-debian-platform check-install`
   on both targets.
6. Run `scripts/run-tests make check-quickshell-qml check-quickshell-health-xvfb
   check-quickshell-settings-xvfb` when QML changed.
7. On each target VM, install the previous release, upgrade to the candidate
   with `./install.sh`, log in, exercise the feature inventory, and run
   `make uninstall`. Record PASS, FAIL or NOT TESTED with evidence.
8. Run `npm --prefix docs ci` and `npm --prefix docs run build` when published
   documentation changed.
9. Run `scripts/run-tests make release-check` and confirm the artifact is named
   `release/dwm-titus-VERSION.tar.gz`.
10. Record the tested Debian and Ubuntu releases, Quickshell version and source
    (Debian package or source build), architectures, X11 environments, known
    limitations, and SHA-256 checksum in the release notes.
11. Tag the release using the `-ubuntu.N` fork suffix (for example
    `v0.8.0-ubuntu.1`) so tags do not collide with upstream's Fedora tags when
    fetching both remotes. Tag only after the required checks pass and the
    maintainer approves publication.

`scripts/run-tests` creates an isolated directory below
`${DWM_TEST_TMP_ROOT:-$HOME/tmp}` and removes it on success, failure, or
interruption. Store disposable VM disks under a separately named directory and
delete it after qualification.

To create the GitHub release and bump to the next minor development version:

```sh
scripts/dwm-titus-release --version v0.8.0 --notes RELEASE_NOTES.md --no-bump
```

`--version` confirms the version already committed in `config.mk`; it does not
rewrite release source. `--dry-run` prints the hashing and upload commands
without writing artifacts or contacting GitHub. The `--iso` options are
inherited from upstream and are unused by this port.

`make release-check` builds the archive twice and verifies identical bytes,
the generated desktop-session path, required archive entries, and the absence
of `config.h` and object files.
