import tempfile
import unittest
from pathlib import Path
from xml.etree import ElementTree as ET
from cuepilot.rekordbox import export_xml

class ExportTests(unittest.TestCase):
    def test_export_is_valid_xml_and_contains_track(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            audio = root / "demo.mp3"
            audio.write_bytes(b"test media placeholder")
            output = root / "collection.xml"
            export_xml([{
                "path": str(audio), "title": "Demo", "artist": "Artist",
                "album": "Album", "duration": 180, "bpm": 128, "key": "C minor"
            }], str(output))
            document = ET.parse(output)
            collection = document.getroot().find("COLLECTION")
            self.assertIsNotNone(collection)
            self.assertEqual(collection.attrib["Entries"], "1")
            track = collection.find("TRACK")
            self.assertEqual(track.attrib["Name"], "Demo")
            self.assertEqual(track.attrib["AverageBpm"], "128")

if __name__ == "__main__":
    unittest.main()
