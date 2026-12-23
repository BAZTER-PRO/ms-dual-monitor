"""Every action used by the workflows must be pinned to a full commit SHA."""
import pathlib
import re
import unittest

WORKFLOWS = pathlib.Path(__file__).resolve().parents[1] / "workflows"
USES = re.compile(r"^\s*(?:-\s*)?uses:\s*(?P<ref>\S+)", re.MULTILINE)
PINNED = re.compile(r"^[\w.-]+/[\w./-]+@[0-9a-f]{40}$")


class ActionsPinnedTest(unittest.TestCase):
    def test_workflows_exist(self):
        self.assertTrue(list(WORKFLOWS.glob("*.yml")))

    def test_every_action_is_pinned_to_a_commit_sha(self):
        unpinned = []
        for workflow in sorted(WORKFLOWS.glob("*.yml")):
            for match in USES.finditer(workflow.read_text(encoding="utf-8")):
                ref = match.group("ref")
                if ref.startswith("./"):
                    continue
                if not PINNED.match(ref):
                    unpinned.append(f"{workflow.name}: {ref}")
        self.assertEqual(unpinned, [])


if __name__ == "__main__":
    unittest.main()
