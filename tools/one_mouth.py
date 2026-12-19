"""Add the mouth rig to the verified One 0.6.5 GLB. Requires NumPy."""
import argparse
import json
import struct
from pathlib import Path

import numpy as np


def build(source, destination):
    data = source.read_bytes()
    size = struct.unpack_from("<I", data, 12)[0]
    doc = json.loads(data[20:20+size])
    binary = bytearray(data[28+size:])
    accessors = doc["accessors"]
    views = doc["bufferViews"]
    types = {5121: "u1", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
    shapes = {1: "SCALAR", 2: "VEC2", 3: "VEC3", 4: "VEC4", 16: "MAT4"}

    def read(index):
        a = accessors[index]
        v = views[a["bufferView"]]
        width = next(k for k, val in shapes.items() if val == a["type"])
        offset = v.get("byteOffset", 0) + a.get("byteOffset", 0)
        return np.frombuffer(binary, types[a["componentType"]],
                             a["count"] * width, offset).reshape(-1, width).copy()

    def write(values, kind=5126):
        arr = np.asarray(values, dtype=types[kind])
        if arr.ndim == 1:
            arr = arr[:, None]
        binary.extend(bytes(-len(binary) % 4))
        payload = arr.tobytes()
        views.append(dict(buffer=0, byteOffset=len(binary), byteLength=len(payload)))
        binary.extend(payload)
        accessors.append(dict(bufferView=len(views)-1, componentType=kind,
                              count=len(arr), type=shapes[arr.shape[1]],
                              min=arr.min(0).tolist(), max=arr.max(0).tolist()))
        return len(accessors)-1

    def bell(x):
        return np.exp(-x*x)

    def smooth(x):
        x = np.clip(x, 0, 1)
        return x*x*(3-2*x)

    names = ["Joy", "Sadness", "Surprise", "Displeasure", "MouthOpen"]
    skin = doc["skins"][0]
    nodes = doc["nodes"]
    head = skin["joints"][4]
    jaw = len(skin["joints"])
    hinge = np.array([0., 1.493, .023])
    if len(skin["joints"]) != 53:
        raise ValueError("Expected the original One 0.6.5 rig")
    nodes[head].setdefault("children", []).append(len(nodes))
    skin["joints"].append(len(nodes))
    nodes.append(dict(name="Jaw", translation=(hinge-[0, 1.45, 0]).tolist()))
    bind = np.eye(4)
    bind[3, :3] = -hinge
    skin["inverseBindMatrices"] = write(
        np.vstack((read(skin["inverseBindMatrices"]), bind.ravel())))

    body = doc["meshes"][0]
    face = body["primitives"][1]
    attrs = {key: read(index) for key, index in face["attributes"].items()}
    triangles = read(face["indices"]).reshape(-1, 3)
    # This continuous edge row follows One's painted vermilion border.
    seam = [4620, 4622, 4624, 2382, 2232, 2230, 2228]
    lower = [seam[0], *range(len(attrs["POSITION"]), len(attrs["POSITION"])+5), seam[-1]]
    for key in attrs:
        attrs[key] = np.vstack((attrs[key], attrs[key][seam[1:-1]]))
    original = attrs["POSITION"]
    for high, low in zip(seam[1:-1], lower[1:-1]):
        match = (triangles == high).any(1)
        below = (original[triangles, 1].min(1) < 1.474)
        triangles[match & below] = np.where(
            triangles[match & below] == high, low, triangles[match & below])
    if len(np.unique(triangles)) != len(original):
        raise ValueError("Mouth edge row did not split cleanly")

    def expression(positions, mouth=None):
        x, y, z = (positions*1000).T
        a = abs(x)
        if mouth is not None:
            y = np.full_like(y, 1476.3)
        mask = smooth((z-30)/50)
        if mouth is not None:
            mask = np.ones_like(y)
        corner = smooth(a/21)*bell(np.maximum(a-22, 0)/11)*bell((y-1476)/13)*mask
        cheek = bell((a-42)/22)*bell((y-1508)/18)*mask
        brow = bell((a-50)/36)*bell((y-1580)/11)*mask
        slope = (a-50)/32*brow
        zero = np.zeros_like(y)
        return [
            np.c_[np.sign(x)*2.1*corner, 4.1*corner+1.6*cheek+1.5*brow, .8*cheek],
            np.c_[zero, -2.0*corner-3.1*slope, zero],
            np.c_[-np.sign(x)*2.8*corner, 3.2*brow, zero],
            np.c_[zero, -1.3*corner+3.2*slope-1.6*brow, zero],
            np.c_[zero, zero, zero],
        ]

    def targets(positions, mouth=False, opening=None):
        deltas = expression(positions, mouth=True if mouth else None)
        if opening is not None:
            deltas[-1][:, 1] = opening
        return [dict(POSITION=write(delta*.001)) for delta in deltas]

    def range_weight(x):
        return 1.-smooth((abs(x)-.008)/.012)

    x,y,z = original.T
    jaw_weight = (1-smooth((y-1.471)/.004))*smooth((y-1.434)/.021)
    jaw_weight *= smooth((z-.018)/.064)*(1-smooth((abs(x)-.025)/.045))
    jaw_weight *= 1.-smooth((y-1.456)/.017)*(1-range_weight(x))
    jaw_weight[seam] = 0.
    jaw_weight[lower] = range_weight(original[lower, 0])
    jaw_weight[lower[0]] = jaw_weight[lower[-1]] = 0.
    joint_array, weights = attrs["JOINTS_0"], attrs["WEIGHTS_0"]
    for i in np.flatnonzero(jaw_weight>1e-5):
        order = np.argsort(-weights[i])[:3]
        jw = jaw_weight[i]
        joint_array[i] = [jaw, *joint_array[i, order]]
        weights[i] = [jw, *(weights[i, order]/weights[i, order].sum()*(1-jw))]
    opening = 2.6*range_weight(x)*bell((y-1.4775)/.004)*smooth((z-.07)/.03)
    opening[lower] = 0
    attrs["TEXCOORD_1"][:,0] = opening / 10
    face["indices"] = write(triangles.ravel(),5123)
    face["targets"] = targets(original, opening=opening)
    for key, values in attrs.items():
        face["attributes"][key] = write(values,5123 if key=="JOINTS_0" else 5126)
    body["extras"] = dict(targetNames=names)
    body["primitives"][0]["targets"] = [
        dict(POSITION=write(np.zeros_like(read(body["primitives"][0]["attributes"]["POSITION"]))))
        for _ in names
    ]

    primitives = []

    def surface(name, positions, indices, influence, color, opening=None):
        positions = np.asarray(positions)
        indices = np.asarray(indices)
        w = np.asarray(influence)
        normals = np.zeros_like(positions)
        a,b,c = positions[indices].transpose(1,0,2)
        n = np.cross(b-a,c-a)
        for col in indices.T:
            np.add.at(normals,col,n)
        normals /= np.maximum(1e-9,np.linalg.norm(normals,axis=1)[:,None])
        doc["materials"].append(dict(name=name,doubleSided=True,pbrMetallicRoughness=dict(
            baseColorFactor=[*color,1.],metallicFactor=0,roughnessFactor=.73)))
        primitives.append(dict(
            attributes=dict(POSITION=write(positions),NORMAL=write(normals),
                TEXCOORD_0=write(np.zeros((len(w),2))),
                TEXCOORD_1=write(np.c_[np.zeros(len(w)) if opening is None else opening/10, np.zeros(len(w))]),
                JOINTS_0=write(np.tile([4,jaw,0,0],(len(w),1)),5123),
                WEIGHTS_0=write(np.c_[1-w,w,np.zeros((len(w),2))])),
            indices=write(indices.ravel(),5123),material=len(doc["materials"])-1,
            targets=targets(positions,True,opening)))

    def strip(first, second, n):
        return [[first+i,second+i,first+i+1] for i in range(n-1)]+[
            [first+i+1,second+i,second+i+1] for i in range(n-1)]

    row = original[seam]
    strength = range_weight(row[:,0])
    strength[[0,-1]]=0
    upper_inner = row + np.c_[np.zeros(7),-.0007*strength,-.0027*strength]
    lower_inner = row + np.c_[np.zeros(7),.00045*strength,-.0027*strength]
    surface("Inner lip",np.vstack([row,upper_inner,row,lower_inner]),
            strip(0,7,7)+strip(14,21,7),np.r_[np.zeros(14),strength,strength],
            [.245,.073,.053], np.r_[opening[seam],opening[seam],np.zeros(14)])
    back = row.copy()
    back[:,2] -= .030*strength
    back[:,1] -= .002*strength
    surface("Mouth cavity",np.vstack([upper_inner,back,lower_inner]),
            strip(0,7,7)+strip(7,14,7),np.r_[np.zeros(7),.52*strength,strength],
            [.051,.009,.012],np.r_[opening[seam],np.zeros(14)])

    def closed_band(rows):
        count = len(rows[0])
        indices = []
        for i in range(len(rows)):
            indices.extend(strip(i*count, ((i+1)%len(rows))*count, count))
        end = [i*count for i in range(len(rows))]
        for i in range(1,len(rows)-1):
            indices.extend([ [end[0],end[i],end[i+1]],
                             [end[0]+count-1,end[i+1]+count-1,end[i]+count-1] ])
        return np.vstack(rows), indices

    def teeth(name,height,weight,color):
        xx=np.linspace(-.014,.014,13)
        zz=.095-32*xx*xx
        top=np.c_[xx,np.full(13,height),zz]
        rim=top.copy()
        rim[:,1]+=.0042 if weight else -.0048
        rim[:,2]-=.0011
        back=top.copy()
        back[:,2]-=.005
        back_rim=rim.copy()
        back_rim[:,2]-=.005
        vertices, faces = closed_band([top,rim,back_rim,back])
        surface(name,vertices,faces,np.full(len(vertices),weight),color)

    teeth("Upper teeth",1.477,0.,[.76,.66,.54])
    teeth("Lower teeth",1.4725,1.,[.49,.40,.34])
    xx=np.linspace(-.012,.012,13)
    top=np.c_[xx,1.473+.0017*(1-(xx/.012)**2),.087-34*xx**2]
    base=top.copy()
    base[:,1]-=.0032
    base[:,2]-=.018
    bottom=top.copy()
    bottom[:,1]-=.0043
    middle=(bottom+base)*.5
    middle[:,1]-=.001
    tongue, faces=closed_band([top,bottom,middle,base])
    surface("Tongue",tongue,faces,np.ones(len(tongue)),[.285,.051,.056])
    root=doc["scenes"][doc.get("scene",0)]["nodes"][0]
    nodes[root]["children"].append(len(nodes))
    nodes.append(dict(name="mouth",skin=0,mesh=len(doc["meshes"])))
    doc["meshes"].append(dict(name="Mouth anatomy",primitives=primitives,extras=dict(targetNames=names)))
    doc["buffers"][0]["byteLength"]=len(binary)
    raw=json.dumps(doc,separators=(",",":")).encode()
    raw+=b" "*(-len(raw)%4)
    destination.write_bytes(struct.pack("<4sIII4s",b"glTF",2,28+len(raw)+len(binary),len(raw),b"JSON")
                            +raw+struct.pack("<I4s",len(binary),b"BIN\0")+binary)


if __name__ == "__main__":
    parser=argparse.ArgumentParser(description=__doc__)
    parser.add_argument("source",type=Path)
    parser.add_argument("destination",type=Path)
    args=parser.parse_args()
    build(args.source,args.destination)
