import importlib.machinery, importlib.util, unittest
from pathlib import Path

loader = importlib.machinery.SourceFileLoader("scale_screens", str(Path(__file__).with_name("scale-screens")))
module = importlib.util.module_from_spec(importlib.util.spec_from_loader(loader.name, loader))
loader.exec_module(module)


class Scale(unittest.TestCase):
    def test_screens(self):
        for name, width, height, mm, expected in (
                ("24 inch Full HD", 1920, 1080, (531, 299), 1), ("27 inch 1440p", 2560, 1440, (597, 336), 1.25), ("27 inch 4K", 3840, 2160, (597, 336), 2),
                ("32 inch 4K", 3840, 2160, (708, 398), 2), ("27 inch 5K", 5120, 2880, (597, 336), 2.75), ("ultrawide", 3440, 1440, (800, 335), 1.25),
                ("14 inch Full HD", 1920, 1080, (309, 174), 1.25), ("14 inch 2.8K", 2880, 1800, (302, 189), 1.75), ("13 inch 3:2", 2256, 1504, (285, 190), 1.5),
                ("13 inch 4K", 3840, 2400, (288, 180), 2.5), ("old laptop", 1366, 768, (309, 174), 1), ("upright 4K", 2160, 3840, (336, 597), 1.75),
                ("4K TV with the ratio as its size", 3840, 2160, (160, 90), 2), ("projector", 1920, 1080, (0, 0), 1), ("virtual machine", 1280, 800, (0, 0), 1)):
            with self.subTest(name):
                self.assertEqual(module.scale(width, height, mm), expected)


if __name__ == "__main__":
    unittest.main()
