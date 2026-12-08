"""Consistency checks for notes-app/deploy (standard library only, no YAML parser).

Run from applications/notes-app:
    python3 -m unittest discover -s tests -v
"""
import re
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DEPLOY = ROOT / "deploy"
BASE = DEPLOY / "kustomize" / "base"
MANIFESTS = DEPLOY / "manifests"


def kustomization_resources(path: Path):
    text = path.read_text(encoding="utf-8")
    block = text.split("resources:", 1)[1]
    return re.findall(r"^\s+-\s+(\S+)\s*$", block.split("\n\n")[0], flags=re.M)


class DeployConsistencyTests(unittest.TestCase):
    def test_manifests_equal_kustomize_base(self):
        base = {p.name for p in BASE.glob("*.yaml")} - {"kustomization.yaml"}
        plain = {p.name for p in MANIFESTS.glob("*.yaml")}
        self.assertEqual(base, plain, "deploy/manifests and kustomize/base must hold the same files")
        for name in sorted(base):
            with self.subTest(file=name):
                self.assertEqual((BASE / name).read_bytes(), (MANIFESTS / name).read_bytes(),
                                 "%s differs between manifests/ and kustomize/base/" % name)

    def test_base_lists_every_file(self):
        listed = set(kustomization_resources(BASE / "kustomization.yaml"))
        present = {p.name for p in BASE.glob("*.yaml")} - {"kustomization.yaml"}
        self.assertEqual(listed, present)

    def test_overlays_reference_base_and_patch_exists(self):
        for overlay in ("dev", "test"):
            with self.subTest(overlay=overlay):
                directory = DEPLOY / "kustomize" / "overlays" / overlay
                self.assertEqual(kustomization_resources(directory / "kustomization.yaml"), ["../../base"])
                text = (directory / "kustomization.yaml").read_text(encoding="utf-8")
                for patch in re.findall(r"path:\s*(\S+)", text):
                    self.assertTrue((directory / patch).is_file(), patch)
                self.assertIn("APP_ENV: %s" % overlay, (directory / "notes-api-configmap-patch.yaml").read_text())

    def test_no_secret_in_applied_directories(self):
        for directory in (MANIFESTS, BASE, DEPLOY / "kustomize" / "overlays"):
            for path in directory.rglob("*.yaml"):
                with self.subTest(file=str(path.relative_to(DEPLOY))):
                    self.assertNotRegex(path.read_text(encoding="utf-8"), r"(?m)^kind:\s*Secret\s*$")

    def test_secret_name_and_keys_consistent(self):
        example = (DEPLOY / "examples" / "notes-db-secret.example.yaml").read_text(encoding="utf-8")
        for path in (BASE / "notes-api-deployment.yaml", BASE / "notes-db-deployment.yaml"):
            text = path.read_text(encoding="utf-8")
            self.assertEqual(set(re.findall(r"name:\s*(notes-db)\n\s+key:", text)), {"notes-db"})
            for key in re.findall(r"key:\s*(\S+)", text):
                self.assertIn("%s:" % key, example)

    def test_images_pinned_or_from_imagestream(self):
        for path in BASE.glob("*deployment.yaml"):
            for image in re.findall(r"image:\s*(\S+)", path.read_text(encoding="utf-8")):
                with self.subTest(image=image):
                    self.assertFalse(image.endswith(":latest") and "/" in image,
                                     "external images must use a pinned tag")

    def test_containerfiles_use_pinned_ubi_images(self):
        for path in ROOT.glob("*/Containerfile"):
            for image in re.findall(r"^FROM\s+(\S+)", path.read_text(encoding="utf-8"), flags=re.M):
                with self.subTest(file=path.parent.name, image=image):
                    self.assertTrue(image.startswith("registry.access.redhat.com/ubi"))
                    self.assertRegex(image, r":\d+(\.\d+)+$")


if __name__ == "__main__":
    unittest.main()
