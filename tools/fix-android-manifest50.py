#!/usr/bin/env python3
"""Normalize Godot 4.5.1 diagnostic AXML before alignment/signing.

Official non-Gradle export duplicates provider authorities and writes Vulkan
flags as text. Restore distinct private providers and correctly typed optional
GPU feature declarations so the intentional GLES fallback remains selectable.
APK entries other than the manifest are copied unchanged in their contents.
"""
from pathlib import Path
import argparse
import shutil
import struct
import zipfile

XML, POOL, RES_IDS, START = 3, 1, 0x180, 0x102
ANDROID_NS = 'http://schemas.android.com/apk/res/android'
FILE_PROVIDER = 'androidx.core.content.FileProvider'
STARTUP_PROVIDER = 'androidx.startup.InitializationProvider'
NONE = 0xffffffff
INT_DEC, INT_HEX, BOOLEAN, STRING = 0x10,0x11,0x12,3
REQUIRED_ID, VERSION_ID = 0x0101028e, 0x01010519
VULKAN = {'android.hardware.vulkan.level':(1, INT_DEC),
          'android.hardware.vulkan.version':(0x400003, INT_HEX)}


def u16(blob,offset):return struct.unpack_from('<H',blob,offset)[0]
def u32(blob,offset):return struct.unpack_from('<I',blob,offset)[0]
def w32(blob,offset,value):struct.pack_into('<I',blob,offset,value)
def ints(seq):return b''.join(struct.pack('<I',i) for i in seq)

def next_size(blob, at, wide):
    n=u16(blob,at) if wide else blob[at]; bit=0x8000 if wide else 0x80
    step=2 if wide else 1
    if n & bit:
        m=u16(blob,at+step) if wide else blob[at+step]
        return ((n&(bit-1))<<(15 if wide else 8))|m,at+step*2
    return n,at+step


def length(n,wide):
    if wide:
        return struct.pack('<H',n) if n<0x8000 else struct.pack('<HH',(n>>16)|0x8000,n&0xffff)
    return bytes([n]) if n<0x80 else bytes([(n>>8)|0x80,n&255])


def read_pool(data):
    hdr=u16(data,2)
    size,count,styles,flags,stringstart,stylestart=struct.unpack_from('<IIIIII',data,4)
    if hdr<28 or size!=len(data):raise ValueError('bad string pool')
    offsets=[u32(data,hdr+4*i) for i in range(count)]; names=[]; utf8=bool(flags&0x100)
    for pos in offsets:
        at=stringstart+pos
        chars,at=next_size(data,at,not utf8)
        n=chars*2
        if utf8:n,at=next_size(data,at,False)
        names.append(bytes(data[at:at+n]).decode('utf-8' if utf8 else 'utf-16le'))
    return names,offsets,utf8,(hdr,styles,flags,stringstart,stylestart)


def append_pool(data,names,offsets,utf8,meta,string):
    if string in names:return data,names.index(string)
    hdr,styles,flags,stringstart,stylestart=meta
    prior=bytes(data[stringstart:stylestart or len(data)]); st_bytes=data[stylestart:] if stylestart else b''
    style_offsets=data[hdr+4*len(offsets):stringstart]
    if len(style_offsets)<4*styles:raise ValueError('broken style offsets')
    wire=string.encode('utf-8' if utf8 else 'utf-16le'); chars=len(string.encode('utf-16le'))//2
    new_tail=prior+length(chars,not utf8)+(length(len(wire),False) if utf8 else b'')+wire+(b'\0' if utf8 else b'\0\0')
    new_tail+=b'\0'*((-len(new_tail))%4)
    new_start=stringstart+4
    new_end=new_start+len(new_tail)
    header=bytearray(data[:hdr]); w32(header,4,new_end+len(st_bytes)); w32(header,8,len(offsets)+1)
    w32(header,16,flags&~1);w32(header,20,new_start);w32(header,24,new_end if stylestart else 0)
    idx=len(names);names.append(string)
    return header+ints(offsets+[len(prior)])+style_offsets+new_tail+st_bytes,idx


def patch_manifest(data, app_id, mode, min_sdk=None):
    if u16(data,0)!=XML or u32(data,4)!=len(data):raise ValueError('bad Android binary-manifest root')
    outer_size=u16(data,2); chunks=[]; p=outer_size
    while p<len(data):
        kind,head,size=struct.unpack_from('<HHI',data,p)
        if head<8 or size<head or size%4 or p+size>len(data):raise ValueError('unrecognized AXML chunk')
        chunks.append((kind,bytearray(data[p:p+size])));p+=size
    pool_i=next(i for i,v in enumerate(chunks) if v[0]==POOL)
    rid_i=next(i for i,v in enumerate(chunks) if v[0]==RES_IDS)
    pool=chunks[pool_i][1]; names,offsets,utf8,meta=read_pool(pool)
    resources=chunks[rid_i][1]; rid_header=u16(resources,2)
    rid=[u32(resources,pos) for pos in range(rid_header,len(resources),4)]
    if len(rid)>len(names):raise ValueError('bad resource ID table')
    required_fields={'required':REQUIRED_ID,'version':VERSION_ID}
    seen={}; features={}; authorities=set(); saw_package=False; saw_gles=False
    for kind, raw in chunks:
        if kind!=START:continue
        head=u16(raw,2); tag=names[u32(raw,head+4)]
        attr_off,attr_size,attr_count=struct.unpack_from('<HHH',raw,head+8)
        if attr_size<20 or head+attr_off+attr_size*attr_count>len(raw):raise ValueError('bad attribute table')
        positions={}
        for i in range(attr_count):
            at=head+attr_off+i*attr_size; ns,idx=struct.unpack_from('<II',raw,at)
            positions[(names[ns] if ns!=NONE else '',names[idx])]=(at,idx)
        def locate(name,ns=ANDROID_NS):return positions.get((ns,name),(None,None))
        def txt(name,ns=ANDROID_NS):
            pos,_=locate(name,ns)
            if pos is None:return None
            return names[u32(raw,pos+16)] if raw[pos+15]==STRING else None
        if tag=='manifest':
            if txt('package','')!=app_id:raise ValueError('unexpected package identity')
            saw_package=True
        elif tag=='uses-sdk' and min_sdk is not None:
            at,_=locate('minSdkVersion')
            if at is None or raw[at+15]!=INT_DEC:raise ValueError('missing typed minSdkVersion')
            w32(raw,at+8,NONE);w32(raw,at+16,min_sdk)
        elif tag=='provider':
            klass=txt('name'); authority=txt('authorities')
            if klass in (FILE_PROVIDER,STARTUP_PROVIDER):
                if klass in seen:raise ValueError('duplicate provider class')
                exported,_=locate('exported')
                if exported is None or raw[exported+15]!=BOOLEAN or u32(raw,exported+16)!=0:raise ValueError('unexpected exported provider')
                if klass==FILE_PROVIDER:
                    grant,_=locate('grantUriPermissions')
                    if grant is None or raw[grant+15]!=BOOLEAN or u32(raw,grant+16)==0:raise ValueError('missing per-URI read grant behavior')
                req=app_id+('.fileprovider' if klass==FILE_PROVIDER else '.androidx-startup')
                if authority not in (req,app_id+'.fileprovider'):raise ValueError(f'provider mismatch: {klass} / {authority}')
                if klass==STARTUP_PROVIDER and authority!=req:
                    pool,i=append_pool(pool,names,offsets,utf8,meta,req);chunks[pool_i]=(POOL,pool)
                    at,_=locate('authorities'); w32(raw,at+8,i); w32(raw,at+16,i)
                seen[klass]=req
                authority=req
            if not authority or authority in authorities:raise ValueError(f'provider authorities not unique: {authority}')
            authorities.add(authority)
        elif tag=='uses-feature':
            name=txt('name')
            if locate('glEsVersion')[0] is not None:
                at,_=locate('glEsVersion'); req,_=locate('required')
                if req is None or raw[req+15]!=BOOLEAN or u32(raw,req+16)==0 or u32(raw,at+16)!=0x30000:
                    raise ValueError('stock GLES 3.0 fallback feature not preserved')
                saw_gles=True
            if name in VULKAN:
                if mode!='vulkan' or name in features:raise ValueError(f'unexpected or repeated {name}')
                for field,(value,typ) in {'required':(0,BOOLEAN),'version':VULKAN[name]}.items():
                    at,index=locate(field)
                    if at is None:raise ValueError(f'missing Vulkan {field}')
                    if index>=len(rid):rid.extend([0]*(index+1-len(rid)))
                    if rid[index] not in (0,required_fields[field]):raise ValueError(f'wrong attribute ID for {field}')
                    rid[index]=required_fields[field]
                    w32(raw,at+8,NONE);struct.pack_into('<HBBI',raw,at+12,8,0,typ,value)
                features[name]=True
    if not saw_package or not saw_gles or len(seen)!=2 or (mode=='vulkan' and features.keys()!=VULKAN.keys()):
        raise ValueError('incomplete stock manifest')
    res=bytearray(resources[:rid_header])+ints(rid);w32(res,4,len(res));chunks[rid_i]=(RES_IDS,res)
    new=bytearray(data[:outer_size])+b''.join(blob for _,blob in chunks);w32(new,4,len(new))
    return new


def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('source',type=Path);p.add_argument('target',type=Path);p.add_argument('variant',choices=['gles','vulkan'])
    a=p.parse_args(); assert a.source.resolve()!=a.target.resolve()
    with zipfile.ZipFile(a.source) as old:
        with a.source.open('rb') as binary:
            if old.start_dir>=16:
                binary.seek(old.start_dir-16)
                if binary.read(16)==b'APK Sig Block 42':raise ValueError('Expected unsigned builder output; refuse to modify signed APK')
        if any(Path(n).suffix.upper() in ('.RSA','.DSA','.SF') for n in old.namelist() if n.startswith('META-INF/')):
            raise ValueError('Expected unsigned builder output; v1 signature detected')
        app='com.bloggerlife.atelier.diagnostics50.'+a.variant
        xml=patch_manifest(old.read('AndroidManifest.xml'),app,a.variant)
        with zipfile.ZipFile(a.target,'w',allowZip64=False,compresslevel=5) as fresh:
            for i in old.infolist():
                if i.filename=='AndroidManifest.xml':fresh.writestr(i,xml,compresslevel=5)
                else:
                    with old.open(i) as fr, fresh.open(i,'w') as to:
                        shutil.copyfileobj(fr,to,1024*1024)
    print('Normalized optional Vulkan attributes and distinct startup/FileProvider authorities for', app)

if __name__=='__main__':main()
