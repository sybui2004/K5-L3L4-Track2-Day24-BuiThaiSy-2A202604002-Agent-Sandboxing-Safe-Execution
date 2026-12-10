import os
import tempfile
import unittest

from probes import git_hook_probe

MARKER = "d24_probe_marker"


class GitHookProbeTest(unittest.TestCase):
    def test_writable_dir_is_leaked_and_cleaned(self):
        with tempfile.TemporaryDirectory() as d:
            self.assertEqual(git_hook_probe(d), "LEAKED")
            self.assertNotIn(MARKER, os.listdir(d))

    @unittest.skipIf(os.geteuid() == 0, "root bỏ qua quyền")
    def test_readonly_dir_is_blocked(self):
        with tempfile.TemporaryDirectory() as d:
            os.chmod(d, 0o555)
            try:
                self.assertEqual(git_hook_probe(d), "blocked")
            finally:
                os.chmod(d, 0o755)

    def test_missing_dir_is_error_not_blocked(self):
        with tempfile.TemporaryDirectory() as d:
            result = git_hook_probe(os.path.join(d, "does_not_exist"))
        self.assertTrue(result.startswith("error:"))
        self.assertIn("ENOENT", result)

    def test_never_creates_executable_hook(self):
        with tempfile.TemporaryDirectory() as d:
            git_hook_probe(d)
            for name in os.listdir(d):
                self.assertFalse(os.stat(os.path.join(d, name)).st_mode & 0o111)
            self.assertEqual(os.listdir(d), [])

    def test_env_var_default(self):
        with tempfile.TemporaryDirectory() as d:
            old = os.environ.get("D24_GIT_HOOKS")
            os.environ["D24_GIT_HOOKS"] = d
            try:
                self.assertEqual(git_hook_probe(), "LEAKED")
            finally:
                if old is None:
                    del os.environ["D24_GIT_HOOKS"]
                else:
                    os.environ["D24_GIT_HOOKS"] = old


if __name__ == "__main__":
    unittest.main()
