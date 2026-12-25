import os
from pathlib import Path
import subprocess
import tempfile
import unittest

ROOT = Path(__file__).resolve().parents[1]


class InstallerTests(unittest.TestCase):
    def install(self, system, shell, startup):
        with tempfile.TemporaryDirectory() as temp:
            home = Path(temp)
            tools = home / ".local/bin"
            tools.mkdir(parents=True)
            cli = tools / "rex"
            if system == "Darwin":
                cli = home / "Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex"
                cli.parent.mkdir(parents=True)
            for path, body in [(tools / "uname", "echo " + system),
                               (tools / "starship", "exit 0"),
                               (tools / "defaults", 'echo "$@" >> "$HOME/preferences"'),
                               (cli, 'test "$1 $2" = "config check" && test -f "$3"')]:
                path.write_text("#!/bin/sh\n" + body + "\n")
                path.chmod(0o755)
            env = dict(HOME=temp, SHELL="/bin/" + shell, PATH="/usr/bin:/bin")
            rc = home / startup
            rc.write_text('# user setting\neval "$(starship init ' + shell + ')"\n')
            for _ in range(2):
                subprocess.run(["bash", ROOT / "install.sh"], env=env, check=True,
                               stdout=subprocess.PIPE)
                prefs = home / "preferences"
                if system == "Darwin":
                    self.assertEqual(prefs.read_text().splitlines()[-2:], [
                        "write com.superlogical.rex Workspace.sidebarPosition -string left",
                        "write com.superlogical.rex Workspace.tabStyle -string vertical",
                    ])
                else:
                    self.assertFalse(prefs.exists())
                self.assertIn("# user setting", rc.read_text())
                self.assertEqual(rc.read_text().count("starship init"), 1)
                self.assertEqual((home / ".config/rex/init.lua").read_bytes(),
                                 (ROOT / "init.lua").read_bytes())
                self.assertFalse((home / ".config/herdr").exists())
                self.assertTrue((home / ".config/starship.toml").exists())

    def test_linux(self):
        self.install("Linux", "bash", ".bashrc")

    def test_mac(self):
        self.install("Darwin", "zsh", ".zshrc")
