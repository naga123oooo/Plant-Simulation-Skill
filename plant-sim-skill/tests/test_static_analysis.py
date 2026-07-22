#!/usr/bin/env python3
"""Dependency-free regression tests for inherited `.psfm` static analysis."""

from __future__ import annotations

import sys
import tempfile
import unittest
from pathlib import Path

PYTHON_DIR = Path(__file__).resolve().parents[1] / "python"
sys.path.insert(0, str(PYTHON_DIR))

from analyze_model import build_report  # noqa: E402
from resolve_inherited import build_index, resolve_nested  # noqa: E402


BASE_UUID = "11111111-1111-1111-1111-111111111111"
FRAME_UUID = "22222222-2222-2222-2222-222222222222"
INSTANCE_UUID = "33333333-3333-3333-3333-333333333333"


class ThreeDInheritanceTests(unittest.TestCase):
    def setUp(self) -> None:
        self.temp = tempfile.TemporaryDirectory()
        self.root = Path(self.temp.name) / "Fixture.psfm"
        (self.root / "UserObjects").mkdir(parents=True)
        (self.root / "Models" / "Fixture").mkdir(parents=True)
        (self.root / "UserObjects" / "AnimatedStation.yaml").write_text(
            f"""InternalClassType: Station
CreateIn3D: true
Name: AnimatedStation
UUID: {BASE_UUID}
3D:
 AnimationObject: \"Door\"
 Poses:
 -
  Name: \"Open\"
  Entries:
  - [Door,inf]
 -
  Name: \"Closed\"
  Entries:
  - [Door,-inf]
 $Objects:
 -
  Name: \"Door\"
  JointType: \"Prismatic Joint\"
  JointVelocity: 0.5
$CustomAttributes:
-
 Name: Animate
 DataType: method
 Value: \"var p := @._3D.Poses; p.moveTo(\\\"Open\\\")\"
""",
            encoding="utf-8",
        )
        (self.root / "Models" / "Fixture" / "$.yaml").write_text(
            f"""InternalClassType: Frame
Name: Fixture
UUID: {FRAME_UUID}
""",
            encoding="utf-8",
        )
        (self.root / "Models" / "Fixture" / "Station.yaml").write_text(
            f"""InternalClassType: Station
Coordinate3D: [1,-2,0]
Name: Station
Origin: {BASE_UUID}
UUID: {INSTANCE_UUID}
3D:
 VisibleGraphicGroups: [\"default\"]
""",
            encoding="utf-8",
        )

    def tearDown(self) -> None:
        self.temp.cleanup()

    def test_3d_child_properties_resolve_independently(self) -> None:
        index = build_index(str(self.root))
        visible, visible_source, visible_hops = resolve_nested(
            INSTANCE_UUID, "3D", "VisibleGraphicGroups", index
        )
        poses, pose_source, pose_hops = resolve_nested(INSTANCE_UUID, "3D", "Poses", index)
        self.assertEqual(visible, '["default"]')
        self.assertEqual(visible_hops, 0)
        self.assertTrue(visible_source.endswith("Station.yaml"))
        self.assertIn('Name: "Open"', poses)
        self.assertEqual(pose_hops, 1)
        self.assertTrue(pose_source.endswith("AnimatedStation.yaml"))

    def test_model_report_preserves_inherited_poses_joints_and_3d_api(self) -> None:
        report = build_report(str(self.root))
        station = next(item for item in report["objects"] if item["name"] == "Station")
        self.assertEqual(station["three_d"]["properties"]["AnimationObject"]["value"], '"Door"')
        self.assertEqual(station["three_d"]["collections"]["Poses"]["names"], ["Closed", "Open"])
        self.assertEqual(station["three_d"]["collections"]["$Objects"]["names"], ["Door"])
        self.assertEqual(station["code_signals"]["three_d_apis"][0]["api"], "poses")
        self.assertEqual(report["mechanisms"]["three_d"]["objects"], 1)
        self.assertEqual(report["mechanisms"]["three_d"]["create_in_3d"], 1)


if __name__ == "__main__":
    unittest.main()
