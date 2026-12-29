from pathlib import Path
from xml.etree.ElementTree import Element,SubElement,ElementTree
from datetime import datetime

def export_xml(rows,destination:str)->str:
    root=Element('DJ_PLAYLISTS',Version='1.0.0'); SubElement(root,'PRODUCT',Name='CuePilot',Version='0.2.0',Company='CuePilot')
    collection=SubElement(root,'COLLECTION',Entries=str(len(rows)))
    for i,r in enumerate(rows,1):
        SubElement(collection,'TRACK',TrackID=str(i),Name=r['title'] or Path(r['path']).stem,Artist=r['artist'] or '',Album=r['album'] or '',Location=Path(r['path']).resolve().as_uri(),TotalTime=str(int(r['duration'] or 0)),AverageBpm=str(r.get('bpm') or 0),Tonality=r.get('key') or '')
    playlists=SubElement(root,'PLAYLISTS'); node=SubElement(playlists,'NODE',Type='0',Name='ROOT',Count='1')
    SubElement(node,'NODE',Name='CuePilot Export '+datetime.now().strftime('%Y-%m-%d %H:%M'),Type='1',KeyType='0',Entries='0')
    path=Path(destination).expanduser().resolve(); path.parent.mkdir(parents=True,exist_ok=True); ElementTree(root).write(path,encoding='utf-8',xml_declaration=True); return str(path)
