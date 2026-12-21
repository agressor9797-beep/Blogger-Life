#!/usr/bin/env python3
"""Compare actual ZIP/APK compression by content; not an FPS, memory, or installation estimate."""
import argparse
import collections
import json
from pathlib import Path
import zipfile


def component(p):
    if p.startswith('lib/'):
        return '/'.join(p.split('/')[:2])
    if not p.startswith('assets/'):
        return 'Android wrapper'
    if p.startswith('assets/data/mocap48/'):
        return 'motion-capture JSON'
    if p.startswith('assets/.godot/imported/'):
        if p.endswith(('.ctex', '.ctexarray', '.s3tc', '.etc2', '.astc')):
            return 'imported textures'
        if p.endswith(('.mesh', '.scn')):
            return 'imported scenes/meshes'
        return 'other imported assets'
    if p.endswith(('.gd', '.gdshader', '.gdshaderinc', '.tscn')):
        return 'game logic and shaders'
    return 'other game assets'


def collect(path):
    cat = collections.defaultdict(collections.Counter)
    files = {}
    with zipfile.ZipFile(path) as a:
        for member in a.infolist():
            if member.is_dir():
                continue
            if member.filename in files:
                raise ValueError(f'Duplicate archive member: {member.filename}')
            files[member.filename] = {'packed':member.compress_size,'raw':member.file_size,'crc':f'{member.CRC:08x}'}
            c = cat[component(member.filename)]
            c.update({'members':1, 'packed':member.compress_size, 'raw':member.file_size})
    return {'size':path.stat().st_size, 'count':len(files), 'components':cat, 'files':files,
            'zip_overhead':path.stat().st_size-sum(f['packed'] for f in files.values())}


def counts(a, b):
    find = lambda cat: {k for k in a['files'].keys() & b['files'].keys() if component(k) == cat}
    for component_name in ('lib/arm64-v8a','lib/armeabi-v7a','imported scenes/meshes','imported textures'):
        names=find(component_name)
        changed=sum(a['files'][n]['crc']!=b['files'][n]['crc'] or a['files'][n]['raw']!=b['files'][n]['raw'] for n in names)
        yield component_name, {'common':len(names), 'changed':changed}


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('baseline',type=Path); p.add_argument('candidate',nargs='?',type=Path); p.add_argument('--json',type=Path)
    args=p.parse_args()
    a=collect(args.baseline); b=collect(args.candidate) if args.candidate else None
    keys=sorted(set(a['components']) | (set(b['components']) if b else set()), key=lambda n:-a['components'][n]['packed'])
    print(f'{args.baseline.name}: {a["size"]:,} bytes in {a["count"]} members (ZIP directory/alignment/signature overhead {a["zip_overhead"]:,} B).')
    if b: print(f'{args.candidate.name}: {b["size"]:,} bytes in {b["count"]} members. Net change: {b["size"]-a["size"]:+,} B ({(b["size"]/a["size"]-1)*100:+.2f}%).')
    print(f'{"Component":26s} {"base APK B":>14s} {"base raw B":>14s}' + (f' {"new APK B":>14s} {"Δ APK B":>12s}' if b else ''))
    for n in keys:
        base=a['components'][n]; new=b['components'][n] if b else None
        print(f'{n:26s} {base["packed"]:14,d} {base["raw"]:14,d}'+(f' {new["packed"]:14,d} {new["packed"]-base["packed"]:+12,d}' if new is not None else ''))
    print('\nLargest baseline members:')
    for name,value in sorted(a['files'].items(),key=lambda kv:-kv[1]['packed'])[:8]:print(f'{value["packed"]:>12,d} {name}')
    if b:
        diff={'added':sorted(b['files'].keys()-a['files'].keys()),'removed':sorted(a['files'].keys()-b['files'].keys()),'common_binary_changes':dict(counts(a,b))}
        print(f'Removed {len(diff["removed"])} and added {len(diff["added"])} members. Common binary content checks: {diff["common_binary_changes"]}.')
        print('Removed game motion clip members:', [n for n in diff['removed'] if component(n)=='motion-capture JSON'])
    else: diff=None
    if args.json:args.json.write_text(json.dumps({'baseline':a,'candidate':b,'diff':diff},ensure_ascii=False,indent=2)+'\n')

if __name__=='__main__':main()
