from pathlib import Path
from xml.etree.ElementTree import Element, SubElement, ElementTree
from datetime import datetime
from .config import project_path

def export_xml(rows, destination: str) -> str:
    root = Element("DJ_PLAYLISTS", Version="1.0.0")
    SubElement(root, "PRODUCT", Name="CuePilot", Version="0.2.0", Company="CuePilot")
    collection = SubElement(root, "COLLECTION", Entries=str(len(rows)))
    for index, row in enumerate(rows, 1):
        track_path = project_path(row["path"], must_exist=True)
        SubElement(
            collection, "TRACK",
            TrackID=str(index),
            Name=row["title"] or track_path.stem,
            Artist=row["artist"] or "",
            Album=row["album"] or "",
            Location=track_path.as_uri(),
            TotalTime=str(int(row["duration"] or 0)),
            AverageBpm=str(row.get("bpm") or 0),
            Tonality=row.get("key") or "",
        )
    playlists = SubElement(root, "PLAYLISTS")
    node = SubElement(playlists, "NODE", Type="0", Name="ROOT", Count="1")
    SubElement(
        node, "NODE",
        Name="CuePilot Export " + datetime.now().strftime("%Y-%m-%d %H:%M"),
        Type="1", KeyType="0", Entries="0",
    )
    output_path = project_path(destination)
    output_path.parent.mkdir(parents=True, exist_ok=True)
    ElementTree(root).write(output_path, encoding="utf-8", xml_declaration=True)
    return str(output_path)
