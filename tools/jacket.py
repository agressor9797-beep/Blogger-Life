"""Run from the same directory as export.py with the MakeHuman system assets.
Re-cut the two-layer field jacket for both HM08 rigs, dropping the source jeans.
"""
from pathlib import Path
import tempfile
import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
from export import character, proxy, books, normal, Asset, out

SOURCE = "male_casualsuit05"


def surface(path, destination):
    # The source UV chart uses a square atlas. Draw in 800-unit pattern space.
    size = 1536
    scale = size / 800

    def read(kind, mode):
        p = path.parent / (SOURCE + '_' + kind + '.png')
        return np.asarray(Image.open(p).convert(mode).resize((size, size), Image.Resampling.LANCZOS),
                          np.float32) / 255

    occlusion = read("ao", "L")
    cloth = read("diffuse", "RGB")
    normal_xy = read("normal", "RGB")[:, :, :2] - .5
    y, x = np.indices(occlusion.shape, dtype=np.float32) / scale
    shirt = (((x > 450) & (x < 555) & (y < 243)) |
             ((x > 661) & (y > 199) & (y < 445)) |
             ((x < 168) & (y < 180)) |
             ((x > 485) & (x < 641) & (y > 440) & (y < 510)))
    # Remove printed stripes but preserve the buttoned placket and occlusion.
    luma = np.mean(cloth, axis=-1)
    stripe = smooth(.15, .55, cloth[:, :, 2])
    lum = np.clip(luma * 3.28, .12, 1.04)
    lum[shirt] = .94 - .25 * stripe[shirt]
    lum *= np.where(shirt, .82 + .18 * occlusion, .5 + .5 * occlusion)
    # Washed cotton twill, with broad slubs and a fine diagonal warp.
    noise = np.random.default_rng(42).standard_normal(x.shape, dtype=np.float32)
    grain = .021 * noise + .026 * np.sin(x * 3.3 + y * 4.7) + .057 * ndimage.gaussian_filter(noise, (.5, 6))
    lum *= 1 + grain + .3 * (normal_xy[:, :, 1] - normal_xy[:, :, 0])
    rgb = np.repeat(lum[:, :, None], 3, axis=2)
    relief = np.zeros_like(lum)
    rough = np.where(shirt, .84, .74) + grain * .94
    # Double topstitch on pocket flaps, contrast tape, and metal snaps.
    accent = Image.new("RGBA", (size, size))
    ink = ImageDraw.Draw(accent)

    def xy(*units):
        return [round(c * scale) for c in units]

    def stitch(x1, y1, x2, y2):
        steps = round(np.hypot(x1-x2, y1-y2) / 2.4)
        for t in range(steps):
            def p(k):
                return xy(x1+(x2-x1)*k/steps, y1+(y2-y1)*k/steps)
            ink.line(p(t)+p(t+.5), '#edcc9f', width=1)

    for cx, cy in [(473,94), (474.8,113), (478,130), (481,149), (484,167), (487,186)]:
        ink.ellipse(xy(cx-1.95,cy-1.95,cx+1.95,cy+1.95), '#534a41')
        ink.ellipse(xy(cx-.8,cy-1,cx+.35,cy+.2), '#d9cdb6')
    for cy in [130, 174]:
        stitch(682, cy + 6, 730, cy + 6)
        for cx in [688, 724]:
            r = np.hypot(x-cx, y-cy)
            metal = r < 3.2
            ink.ellipse(xy(cx-3,cy-3,cx+3,cy+3), '#332a29')
            ink.ellipse(xy(cx-2.2,cy-2.2,cx+2.2,cy+2.2), '#d58342')
            ink.arc(xy(cx-2,cy-2,cx+2,cy+2), 187, 300, '#ffe2b7', 2)
            relief += .91 * np.exp(-.32 * r**2)
            rough[metal] = .36
    # Woven mountain patch on the left chest above the pocket.
    ink.rounded_rectangle(xy(512, 618, 545, 635), radius=3, fill='#302f38', outline='#ca9b66', width=2)
    ink.polygon(xy(516,630,523,623,526,626,531,621,541,630), fill='#ffca85')
    ink.polygon(xy(523,630,531,624,536,630), fill='#302f38')
    ink.ellipse(xy(534,621,537,624), '#fb7951')
    for xx in (501, 715):
        stitch(xx, 641, xx + (4 if xx == 501 else -4), 660)
    # Arm patch in the same colour as the chest insignia.
    ink.polygon(xy(306,310,320,295,334,309,332,319,316,324), '#302f38', '#db9a5c', width=2)
    ink.line(xy(313,307,323,314,322,303), '#ffca85', width=4)
    ink.line(xy(317,303,327,310,326,299), '#dc925a', width=3)
    paint = np.asarray(accent, dtype=np.float32) / 255
    rgb = rgb * (1 - paint[:, :, 3:]) + paint[:, :, :3]
    relief += paint[:, :, 3] * .33
    dy, dx = np.gradient(ndimage.gaussian_filter(relief + .8 * grain, .55))
    normal_xy = normal_xy * 1.42 + np.stack([-dx, dy], axis=-1)

    def output(data):
        return Image.fromarray((np.clip(data, 0, 1) * 255 + .5).astype("uint8"))

    output(rgb).save(destination)
    packed = np.dstack((normal_xy + .5, rough))
    output(packed).resize((1024, 1024), Image.Resampling.LANCZOS).save(out / 'top10-pbr.webp', quality=89)


def islands(n, triangles):
    rows = triangles.ravel()
    cols = np.roll(triangles, 1, axis=1).ravel()
    graph = coo_matrix((np.ones(len(rows)), (rows, cols)), shape=(n, n))
    return connected_components(graph, directed=False)[1]


def refine(v, vi, uv, tri, w, morphs):
    # Split edges once. Use welded endpoints for interpolation of positions
    # and normals, but split UV seams for the shirt, lapels and pockets.
    e = np.stack([tri, np.roll(tri, -1, axis=1)], axis=2).reshape(-1, 2)
    edges, m = np.unique(np.sort(e, axis=1), axis=0, return_inverse=True)
    mid = m.reshape(-1, 3) + len(vi)
    a, b, c = tri.T
    i, j, k = mid.T
    faces = np.vstack([np.column_stack(t) for t in
                       [(a,i,k), (i,b,j), (k,j,c), (i,j,k)]])
    welded, mapping = np.unique(np.sort(vi[edges],axis=1),axis=0,return_inverse=True)
    p, q = welded.T
    n = normal(v, vi[tri])
    delta = v[q] - v[p]
    dot = (n[p] * n[q]).sum(axis=1)
    offset = ((delta * n[q]).sum(1)[:,None] * n[q] -
              (delta * n[p]).sum(1)[:,None] * n[p]) * .115
    offset *= np.clip(dot[:,None] * 2, 0, 1)

    def split(array):
        return np.vstack([array, (array[p] + array[q]) / 2])

    pos = split(v)
    pos[len(v):] += offset
    return (pos, np.r_[vi, mapping.ravel() + len(v)],
            np.vstack([uv, uv[edges].mean(1)]), faces, split(w),
            {name:split(d) for name,d in morphs.items()})


def smooth(a, b, v):
    t = np.clip((v-a)/(b-a), 0, 1)
    return t*t*(3-2*t)


def tailor(v, panels, female):
    x, y, z = v.T
    h = 1.61 if female else 1.76
    u, r = y / h, np.abs(x) / h
    shell = panels == 1
    shirt = panels == 2
    front = smooth(.036, .107, z)
    torso = 1 - smooth(.115, .165, r)
    low = torso * (1 - smooth(.507, .67, u))
    # Raise and taper the original coat. Carry the concealed placket down
    # to the same hem so no gap opens over low-waisted bottoms.
    for group, target in [(shell, .493 if female else .511), (shirt, .497 if female else .515)]:
        y[group] += low[group] * (target * h - y[group].min())
    dart = torso * (1 - smooth(.01, .115, np.abs(u - .623)))
    if female:
        # Correct the original men's pattern lifting at the front and
        # dipping over the side seam on the female hip targets.
        band = shell * (1 - smooth(.50, .59, u)) * (1 - smooth(.14, .16, r))
        y += band * (.017 * smooth(.109, .132, r) - .028 * front)
        x *= 1 - .058 * band * smooth(.092, .127, r)
    x *= 1 - low * (.048 if female else .008) - dart * (.118 if female else .046)
    z -= dart * (z-.019) * (.145 if female else .079)
    z += low * (z-.019) * .044
    # Give the inner layer clearance and open the lapels along their edge.
    outer = ~shirt
    splay = front * (1 - smooth(.01, .127, np.abs(x))) * outer
    x += np.sign(x) * splay * .027 * (1 - smooth(.765, .852, u))
    z += outer * front * (.008 + (.013 if female else .003) * smooth(.59,.72,u))
    # Bring the pointed facings just clear of the shell below the chest.
    z += (panels == 0) * front * .006
    y -= smooth(.811,.87,u) * (.023 if female else .02)
    # Slim the sleeves at the wrist along the same axes as the game's tailor.
    elbow = np.array([.313, 1.101, .025] if female else [.355, 1.208, .019])
    wrist = np.array([.424, .98, .161] if female else [.488, 1.082, .207])
    axis = wrist - elbow
    mirror = np.ones_like(v)
    mirror[:,0] = np.sign(x)
    q = v * mirror - elbow
    t = q @ axis / (axis @ axis)
    radius = q - t[:, None] * axis
    width = smooth(.13, .194, r) * (.054 + .21 * smooth(.09, .92, t))
    v -= radius * mirror * width[:,None]
    return v


def make(sex, tex):
    b, joints, morphs, _ = character(sex)
    fit, vi, uv, tri, weights, _ = proxy(SOURCE)
    rest = fit(b) * .1
    panels = islands(len(rest), vi[tri])
    chart = islands(len(vi), tri)
    assert np.array_equal(np.bincount(panels), [277, 1659, 373, 886])
    keep = panels[vi] != 3
    tri = (keep.cumsum()-1)[tri[keep[tri[:,0]]]]
    # Integer U offsets select shell (0), lapel and flap (1), or shirt (2).
    uv[np.isin(chart, [0,1,4,5,10,11]),0] += 1
    uv[panels[vi] == 2,0] += 2
    v = tailor(rest.copy(), panels, sex == 'female')
    targets = {k: fit(b + morphs[k])*.1 - rest for k in ['weight','muscle']}
    glb = Asset(joints)
    glb.texture_size = 1024
    v, vi, uv, tri, weights, targets = refine(v, vi[keep], uv[keep], tri, weights, targets)
    glb.mesh("top10", v, vi, uv, tri, weights, tex, targets)
    glb.save(out / (sex[0] + '-top10.glb'))


if __name__ == '__main__':
    assert books[SOURCE]['license'] == "CC0"
    with tempfile.TemporaryDirectory() as tmp:
        tex = Path(tmp) / 'twill.png'
        surface(proxy(SOURCE)[-1], tex)
        for sex in ['female', 'male']:
            make(sex, tex)
