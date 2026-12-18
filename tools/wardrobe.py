"""Run from the same asset directory as export.py."""
from export import *

items = {
    'hair': (5, 'afro01 bob01 bob02 braid01 short01 short03 short04 cortu_short_messy_hair cortu_straight_bangs toigo_blunt_bob_with_bangs culturalibre_hair_05'),
    'top': (3, 'namuhekam_male_polo_shirt elvs_male_shirt_untucked_bd1 elvs_male_shirt_tie_tucked1 mindfront_knitted_sweater_01 mindfront_knitted_sweater_02 mindfront_lusekofta elvs_male_boho_top1'),
    'pants': (3, 'toigo_harem_pants toigo_wool_pants elvs_jeans_bootcut elvs_male_trouser_with_chain elvs_disco_pants_skinny mindfront_female_trousers_1 elvs_gored_elephant_pants'),
    'shoe': (3, 'punkduck_tennis_shoes mindfront_shoes_oxford_male shoes01 shoes03 culturalibre_sneakers'),
}

def export_item(sex, base, joints, morphs, head, kind, i, name):
    key = kind + str(i)
    fit,vi,uvs,idx,w,tex = proxy(name)
    assert books[name]['license'] in ('CC0','CC-BY') and tex.is_file()
    rest=fit(base)
    v=rest.copy()
    h=base[ids,1].max()
    if kind=='top':
        torso=np.clip((.19-abs(v[:,0])/h)*18,0,1)
        low=np.clip((.65-v[:,1]/h)*10,0,1)*torso
        v[:,0]*=1+.14*low
        v[:,2]+=np.where(v[:,2]>0,1,-1)*.20*low
        hem=v[torso>.8,1].min()
        v[:,1]-=low*max(0,hem-.515*h)
    if kind=='pants':
        trim=np.clip((v[:,1]/h-.515)*17,0,1)
        v[:,0]*=1-trim*.09
        v[:,2]*=1-trim*.09
        v[:,1]-=np.maximum(v[:,1]-.556*h,0)*.8
    if kind=='hair':
        v[:,0]*=1.04
        v[:,1]+=.06*np.clip(v[:,1]-head[1],0,1)
        w[:]=0
        w[:,names.index('head')]=1
    targets={k:(fit(base+morphs[k])-rest)*.1 for k in (['face'] if kind=='hair' else ['weight','muscle'])}
    glb=Asset(joints)
    glb.texture_size=512
    glb.mesh(key,v*.1,vi,uvs,idx,w,tex,targets)
    glb.save(out/(sex[0]+'-'+key+'.glb'))

if __name__=='__main__':
    for sex in ['female','male']:
        model=character(sex)
        print(sex,model[1]['head'],model[1]['spine_03'],model[1]['hand_l'])
        for kind,(first,items_list) in items.items():
            for i,name in enumerate(items_list.split(),first):
                export_item(sex,*model,kind,i,name)
    (out/'wardrobe.json').write_text(json.dumps(credits,ensure_ascii=False,indent=2))
