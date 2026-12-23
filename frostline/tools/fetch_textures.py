"""Downloads CC0 textures from Poly Haven and resizes them for mobile."""
import json,subprocess,sys,os,io,urllib.request
from concurrent.futures import ThreadPoolExecutor
from PIL import Image
OUT=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','assets','tex')
WANT={'snow':'snow_02','rock':'rock_face_03','forest':'forest_leaves_02','moss':'mossy_rock','sand':'aerial_sand','sandstone':'large_sandstone_blocks','asphalt':'asphalt_02','concrete':'concrete_wall_006','beach':'coast_sand_01','bark':'bark_brown_02','dirt':'brown_mud_leaves_01','planks':'weathered_planks'}
H={'User-Agent':'texture-fetch/1.0'}
get=lambda u: urllib.request.urlopen(urllib.request.Request(u,headers=H),timeout=60).read()
def one(kv):
    n,a=kv
    try: f=json.loads(get('https://api.polyhaven.com/files/'+a))
    except Exception as e: return n+' FAIL '+a+str(e)
    d=f.get('Diffuse') or f.get('diffuse') or f.get('Color'); nr=f['nor_gl']
    Image.open(io.BytesIO(get(d['1k']['jpg']['url']))).convert('RGB').resize((512,512),3).save(f'{OUT}/{n}.jpg',quality=88)
    Image.open(io.BytesIO(get(nr['1k']['jpg']['url']))).convert('RGB').resize((512,512),3).save(f'{OUT}/{n}_n.jpg',quality=90)
    return n+' ok'
print(list(ThreadPoolExecutor(6).map(one,WANT.items())))
