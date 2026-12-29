import tempfile,unittest
from pathlib import Path
from cuepilot.rekordbox import export_xml
from xml.etree import ElementTree as ET
class ExportTests(unittest.TestCase):
    def test_export_is_valid_xml(self):
        with tempfile.TemporaryDirectory() as d:
            p=Path(d)/"collection.xml"
            export_xml([{"path":str(Path(d)/"demo.mp3"),"title":"Demo","artist":"Artist","album":"Album","duration":180}],str(p))
            root=ET.parse(p).getroot()
            self.assertEqual(root.tag,"DJ_PLAYLISTS")
            self.assertEqual(root.find("COLLECTION").attrib["Entries"],"1")
if __name__=="__main__":unittest.main()
