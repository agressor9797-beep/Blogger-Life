import re, struct, sys
from pathlib import Path
DROP=re.compile(r'(?:^|[/._-])(?:01[_-]noir|02[_-]ash|03[_-]vesper|04[_-]iris|ash[_-]preview|ash[_-]v2|street[-_]?signal|street[-_]v65|street65)(?=$|[/._-])',re.I)

def rejected_resources(names):
    return sorted({n for n in names if DROP.search(n)})

def list_pck(path):
    # Godot 4.5 exports standalone format-3 packs; reject encrypted/unknown directories.
    with path.open('rb') as f:
        magic,fmt,major,minor,_,flags,_,offset=struct.unpack('<4s5I2Q',f.read(40))
        end=path.stat().st_size
        if (magic,fmt,major,minor)!=(b'GDPC',3,4,5) or flags&1 or not 40<=offset<=end-4:
            raise ValueError('unsupported PCK directory')
        f.seek(offset)
        count,=struct.unpack('<I',f.read(4))
        if not 1<=count<=100000: raise ValueError('invalid PCK count')
        for _ in range(count):
            size,=struct.unpack('<I',f.read(4))
            if not 1<=size<=8192 or f.tell()+size+36>end: raise ValueError('invalid PCK entry')
            yield f.read(size).rstrip(b'\0').decode('utf-8')
            f.seek(36,1)

if __name__=='__main__':
    path=Path(sys.argv[1])
    if path.is_dir():
        if not (path/'project.godot').is_file(): raise SystemExit('not a Godot project')
        names=[f.relative_to(path).as_posix() for f in path.rglob('*') if f.is_file() and not any(p.startswith('.') for p in f.relative_to(path).parts)]
    else:
        names=list(list_pck(path))
    found=rejected_resources(names)
    if found: raise SystemExit('Unexpected outfit assets:\n'+'\n'.join(found))
    print(f'{len(names)} files checked; no Ash or Street Signal assets')
