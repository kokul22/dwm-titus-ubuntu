#!/usr/bin/env python3
"""Initial-update ordering, failure, repository probing, and completion regressions (apt)."""
import importlib.machinery
import importlib.util
import json
from pathlib import Path
import subprocess
import sys
import tempfile
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
sys.dont_write_bytecode = True


def load(name, path):
    loader = importlib.machinery.SourceFileLoader(name, str(path))
    spec = importlib.util.spec_from_loader(name, loader)
    module = importlib.util.module_from_spec(spec)
    loader.exec_module(module)
    return module


worker = load("initial_worker", ROOT / "scripts/dwm-initial-update-root")
client = load("initial_client", ROOT / "scripts/dwm-initial-update")


class InitialUpdateTests(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.work = Path(self.temp.name)
        self.state = self.work / "state"
        self.state.mkdir()

    def transaction(self, codes):
        commands = []

        def run(command, **_kwargs):
            commands.append(command)
            self.assertFalse((self.state / "complete.json").exists())
            value = codes[len(commands) - 1]
            if isinstance(value, Exception):
                raise value
            return subprocess.CompletedProcess(command, value)

        worker.update(self.state, run)
        return commands

    def test_success_requires_index_refresh_then_confirmed_full_upgrade(self):
        commands = self.transaction([0, 0])
        self.assertEqual(commands[0][0], "/usr/bin/apt-get")
        self.assertEqual(commands[0][-1], "update")
        self.assertEqual(commands[1][-1], "full-upgrade")
        for command in commands:
            # apt must fail fast on a held lock and never auto-confirm.
            self.assertIn("DPkg::Lock::Timeout=0", command)
            self.assertNotIn("-y", command)
            self.assertNotIn("--yes", command)
            self.assertFalse(any("Assume-Yes" in part for part in command))
        self.assertGreater(json.loads((self.state / "complete.json").read_text())["completed_at"], 0)

    def test_failed_index_refresh_never_records_success(self):
        with self.assertRaises(RuntimeError):
            self.transaction([100])
        self.assertFalse((self.state / "complete.json").exists())

    def test_cancelled_or_failed_upgrade_is_retryable(self):
        with self.assertRaises(RuntimeError):
            self.transaction([0, 1])
        self.assertFalse((self.state / "complete.json").exists())
        self.transaction([0, 0])
        self.assertTrue((self.state / "complete.json").exists())

    def test_interrupted_refresh_is_not_completion(self):
        with self.assertRaises(RuntimeError):
            self.transaction([subprocess.TimeoutExpired("apt-get", 300)])
        self.assertFalse((self.state / "complete.json").exists())

    def test_sources_parse_deb822_and_one_line_formats_and_drop_non_http(self):
        apt = self.work / "apt"
        (apt / "sources.list.d").mkdir(parents=True)
        (apt / "sources.list").write_text(
            "# comment\n"
            "deb [arch=amd64 signed-by=/k.gpg] http://deb.debian.org/debian trixie main\n"
            "deb cdrom:[Debian]/ trixie main\n"
            "deb https://security.debian.org/debian-security trixie-security main # trailing\n")
        (apt / "sources.list.d" / "ubuntu.sources").write_text(
            "Types: deb\nURIs: http://archive.ubuntu.com/ubuntu https://mirror.test/ubuntu\n"
            "Suites: resolute\nComponents: main\n\n"
            "Types: deb\nURIs: http://deb.debian.org/debian\nSuites: trixie-backports\n")
        real = Path

        def mapped(value, *rest):
            text = str(value)
            if text.startswith("/etc/apt"):
                return real(str(apt) + text[len("/etc/apt"):], *rest)
            return real(value, *rest)

        with patch.object(worker, "Path", side_effect=mapped):
            self.assertEqual(worker.sources(), [
                "http://deb.debian.org/debian", "https://security.debian.org/debian-security",
                "http://archive.ubuntu.com/ubuntu", "https://mirror.test/ubuntu"])

    def test_probe_succeeds_on_first_reachable_source(self):
        results = [subprocess.CompletedProcess([], 7), subprocess.CompletedProcess([], 0)]
        with patch.object(worker, "sources", return_value=["https://a.test/", "https://b.test/", "https://c.test/"]), \
                patch.object(worker.subprocess, "run", side_effect=results) as run:
            self.assertEqual(worker.probe(), 0)
        self.assertEqual(run.call_count, 2)
        self.assertEqual(run.call_args.args[0][0], "/usr/bin/curl")
        self.assertEqual(run.call_args.args[0][-1], "https://b.test/")

    def test_probe_is_bounded_and_offline_without_reachable_sources(self):
        many = [f"https://m{index}.test/" for index in range(20)]
        with patch.object(worker, "sources", return_value=many), \
                patch.object(worker.subprocess, "run", side_effect=subprocess.TimeoutExpired("curl", 20)) as run:
            self.assertEqual(worker.probe(), 1)
        self.assertLessEqual(run.call_count, 6)
        with patch.object(worker, "sources", return_value=[]), patch.object(worker.subprocess, "run") as run:
            self.assertEqual(worker.probe(), 1)
        run.assert_not_called()

    def test_only_debian_family_is_supported(self):
        for release, expected in (({"ID": "debian"}, True), ({"ID": "ubuntu", "ID_LIKE": "debian"}, True),
                                  ({"ID": "linuxmint", "ID_LIKE": "ubuntu debian"}, True),
                                  ({"ID": "fedora"}, False), ({"ID": "arch"}, False)):
            with self.subTest(release=release), patch.object(worker.platform, "freedesktop_os_release", return_value=release):
                self.assertEqual(worker.is_ubuntu(), expected)

    def test_root_entry_refuses_non_interactive_or_unprivileged_runs(self):
        with patch.object(sys, "argv", ["dwm-initial-update-root", "run"]), \
                patch.object(worker.os, "geteuid", return_value=1000), self.assertRaises(RuntimeError):
            worker.main()
        with patch.object(sys, "argv", ["dwm-initial-update-root", "bogus"]), self.assertRaises(RuntimeError):
            worker.main()

    def test_offline_or_completed_installs_do_not_offer(self):
        image = self.work / "image"
        complete = self.work / "complete"
        with patch.object(client, "PENDING", image), patch.object(client, "COMPLETE", complete):
            self.assertFalse(client.pending())
            image.touch()
            self.assertTrue(client.pending())
            complete.touch()
            self.assertFalse(client.pending())

    def test_writable_helper_cannot_be_elevated(self):
        helper = self.work / "writable-helper"
        helper.write_text("untrusted fixture")
        helper.chmod(0o666)
        with self.assertRaises(RuntimeError):
            client.trusted(helper)
        with self.assertRaises(RuntimeError):
            worker.trusted(helper)

    def test_authorization_denial_keeps_update_pending(self):
        with patch.object(client, "pending", return_value=True), patch.object(client, "trusted"), \
                patch.object(client.subprocess, "run", return_value=subprocess.CompletedProcess([], 126)) as run, \
                patch("builtins.input", return_value=""):
            self.assertEqual(client.terminal(), 126)
        self.assertEqual(run.call_args.args[0], ["/usr/bin/pkexec", str(client.HELPER), "run"])
        self.assertFalse((self.state / "complete.json").exists())


if __name__ == "__main__":
    unittest.main()
