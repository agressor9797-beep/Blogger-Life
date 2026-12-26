"""One original vector glyph for the exact branded title on older Android fonts.
No third-party font outlines or font asset. Run: python build_pinkcozy_glyph.py path/to/pinkheart.ttf
Requires fontTools. COLR v0 has a monochrome outline fallback for monochrome rasterizers.
"""
from pathlib import Path
import sys
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen
from fontTools.colorLib.builder import buildCOLR, buildCPAL
def outline(commands):
 p=TTGlyphPen(None)
 for action,coords in commands:
  getattr(p,action)(*coords)
 return p.glyph()
heart=outline([("moveTo",[(510,10)]),("qCurveTo",[(453,57),(210,246),(125,357)]),("qCurveTo",[(58,444),(62,542)]),("qCurveTo",[(67,703),(215,749)]),("qCurveTo",[(379,800),(503,644)]),("qCurveTo",[(650,802),(812,742)]),("qCurveTo",[(955,694),(955,538)]),("qCurveTo",[(955,433),(891,354)]),("qCurveTo",[(824,258),(612,96),(510,10)]),("closePath",[])])
shine=outline([("moveTo",[(150,569)]),("qCurveTo",[(160,667),(245,683)]),("qCurveTo",[(309,694),(316,666)]),("qCurveTo",[(320,648),(283,637)]),("qCurveTo",[(229,620),(200,568)]),("qCurveTo",[(167,510),(154,535)]),("qCurveTo",[(149,545),(150,569)]),("closePath",[])])
f=FontBuilder(1000,isTTF=True)
f.setupGlyphOrder([".notdef","pinkHeart","pinkFill","pinkShine"]);f.setupCharacterMap({0x1fa77:"pinkHeart"})
f.setupGlyf({".notdef":outline([]),"pinkHeart":heart,"pinkFill":heart,"pinkShine":shine})
f.setupHorizontalMetrics({n:(1024,0 if n==".notdef" else 60) for n in f.font.getGlyphOrder()})
f.setupHorizontalHeader(ascent=900,descent=-130)
f.setupNameTable({"familyName":"Atelier Pink Heart","styleName":"Regular","uniqueFontIdentifier":"AtelierPinkHeart-1","fullName":"Atelier Pink Heart","psName":"AtelierPinkHeart","version":"Version 1.0"})
f.setupOS2(sTypoAscender=900,sTypoDescender=-130,usWinAscent=900,usWinDescent=130);f.setupPost()
f.font["COLR"]=buildCOLR({"pinkHeart":[("pinkFill",0),("pinkShine",1)]},version=0,glyphMap=f.font.getReverseGlyphMap())
f.font["CPAL"]=buildCPAL([[(1,.52,.70,1),(1,.82,.89,1)]])
f.save(sys.argv[1])
