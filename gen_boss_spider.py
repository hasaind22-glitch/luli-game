from PIL import Image, ImageEnhance
import glob, os, numpy as np
src='/tmp/spider_render/out'
dst='/home/hatch/workspace/luli-game/assets/boss_spider'
os.makedirs(dst,exist_ok=True)
box=None
files=[]
for pat in ['walk','idle','attack','jump','death']:
    for f in sorted(glob.glob(f'{src}/{pat}*.png')):
        files.append(f)
        b=Image.open(f).getchannel('A').getbbox()
        box=b if box is None else (min(box[0],b[0]),min(box[1],b[1]),max(box[2],b[2]),max(box[3],b[3]))
pad=24
box=(max(0,box[0]-pad),max(0,box[1]-pad),box[2]+pad,box[3]+pad)
print('crop',box)
for f in files:
    im=Image.open(f).convert('RGBA').crop(box)
    im=im.transpose(Image.FLIP_LEFT_RIGHT)  # face right like procedural boss
    a=np.asarray(im).astype(np.float32)
    rgb=a[:,:,:3]; alpha=a[:,:,3]
    lum=rgb.mean(axis=2,keepdims=True)
    # Luli grade: crush to black-blue shadow, keep facet highlights, boost crimson eyes
    graded=rgb.copy()
    graded[:,:,0]=rgb[:,:,0]*0.82
    graded[:,:,1]=rgb[:,:,1]*0.86
    graded[:,:,2]=rgb[:,:,2]*1.08+6
    red=(rgb[:,:,0]>90)&(rgb[:,:,0]>rgb[:,:,1]*1.7)&(rgb[:,:,0]>rgb[:,:,2]*1.5)
    graded[red,0]=np.clip(rgb[red,0]*1.35+30,0,255)
    graded[red,1]=rgb[red,1]*0.55
    graded[red,2]=rgb[red,2]*0.55
    out=np.dstack([np.clip(graded,0,255),alpha]).astype(np.uint8)
    im=Image.fromarray(out)
    w=720; h=int(im.height*w/im.width)
    im=im.resize((w,h),Image.LANCZOS)
    name=os.path.basename(f)
    # walk01 -> walk1 etc to match _add_anim %d
    import re
    m=re.match(r'([a-z]+)0*(\d+)\.png',name)
    name=f"{m.group(1)}{int(m.group(2))}.png"
    im.save(f'{dst}/{name}',optimize=True)
    print(name,im.size)
