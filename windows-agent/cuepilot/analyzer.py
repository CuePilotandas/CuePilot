from pathlib import Path
from mutagen import File as MutagenFile

def read_tags(path:str)->dict:
    p=Path(path).expanduser().resolve(strict=True)
    if not p.is_file(): raise ValueError('Path is not a file')
    audio=MutagenFile(str(p),easy=True); tags=audio or {}; info=getattr(audio,'info',None)
    duration=float(info.length) if info and getattr(info,'length',None) else None
    def first(k):
        v=tags.get(k) if hasattr(tags,'get') else None
        return str(v[0]) if v else None
    return {'path':str(p),'title':first('title') or p.stem,'artist':first('artist'),'album':first('album'),'duration':duration,'status':'tagged'}
