import sys, subprocess, os
from PIL import Image, ImageDraw
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import crest_gen
league=sys.argv[1]; teams=crest_gen.LEAGUES[league]
os.makedirs("png",exist_ok=True)
names=[t[0] for t in teams]
for n in names:
    subprocess.run(["rsvg-convert","-w","220","-h","220",f"svg/{n}.svg","-o",f"png/{n}.png"],check=True)
    subprocess.run(["rsvg-convert","-w","32","-h","32",f"svg/{n}.svg","-o",f"png/{n}_32.png"],check=True)
cols=5; rows=(len(names)+cols-1)//cols
img=Image.new("RGB",(cols*240,rows*260+70),(18,22,30)); d=ImageDraw.Draw(img)
for i,(n,t) in enumerate(zip(names,teams)):
    x=(i%cols)*240+10; y=(i//cols)*260+8
    im=Image.open(f"png/{n}.png").convert("RGBA"); img.paste(im,(x,y),im)
    d.text((x+20,y+228),f"{n}  {t[1]}",fill=(220,220,220))
for i,n in enumerate(names):
    im=Image.open(f"png/{n}_32.png").convert("RGBA"); img.paste(im,(20+i*46,rows*260+20),im)
img.save(f"sheet_{league}.png")
