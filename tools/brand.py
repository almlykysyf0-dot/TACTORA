"""Render the original TACTORA symbol at app, tray and installer resolutions."""
from pathlib import Path
from PIL import Image,ImageDraw
root=Path(__file__).resolve().parent.parent
out=root/'assets'
out.mkdir(exist_ok=True)
im=Image.new('RGBA',(2048,2048))
d=ImageDraw.Draw(im)
parts=['<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 128 128">']
def rect(x,y,w,h,r,c):
 parts.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{c}"/>')
 d.rounded_rectangle(tuple(i*16 for i in (x,y,x+w,y+h)),r*16,fill=c)
rect(2,2,124,124,30,'#0C1019')
rect(16,24,96,80,17,'#253650')
rect(19,27,90,74,14,'#111D30')
for x,y,w,h,c in [(36,20,56,10,'#35E1DD'),(36,98,56,10,'#547DFF'),(12,43,10,42,'#547DFF'),(106,43,10,42,'#35E1DD')]:
 rect(x,y,w,h,5,c)
rect(42,45,44,10,5,'#F4F7FF')
rect(59,51,10,33,5,'#F4F7FF')
parts.append('</svg>')
(out/'tactora.svg').write_text('\n'.join(parts))
im=im.resize((512,512),Image.Resampling.LANCZOS)
im.save(out/'tactora.png')
im.save(out/'tactora.ico',sizes=[(s,s) for s in (16,20,24,32,40,48,64,128,256)])
(root/'windows/runner/resources/app_icon.ico').write_bytes((out/'tactora.ico').read_bytes())
