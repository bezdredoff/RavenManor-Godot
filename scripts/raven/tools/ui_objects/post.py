"""Grades the raw renders of make.py to the painted Match-3 tiles."""
import os,sys,cv2,numpy as np
GAME=os.path.join(os.path.dirname(os.path.abspath(__file__)),'../../../../assets/raven/ui/objects')
# grade to the painted tiles: deeper tone, more colour, a soft dark contour, glow for fire
for n in sys.argv[2:]:
    a=cv2.imread(f'{sys.argv[1]}/{n}.png',-1).astype(np.float32)/255; al=a[...,3]; c=a[...,:3]; S=a.shape[0]
    c=np.clip(c,0,1); c=c**0.96; c=c*c*(3-2*c)*.45+c*.55
    h=cv2.cvtColor(c.astype(np.float32),cv2.COLOR_BGR2HSV); h[...,1]=np.clip(h[...,1]*1.18,0,1); c=cv2.cvtColor(h,cv2.COLOR_HSV2BGR)
    b=cv2.GaussianBlur(c,(0,0),S/300); c=np.clip(c+(c-b)*.8,0,1)
    k=cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(max(3,S//85)|1,)*2); o=cv2.GaussianBlur(cv2.dilate(al,k),(0,0),S/400)
    ink=np.array([.10,.03,.09]); oa=np.maximum(o*.9,al); C=(c*al[...,None]+ink*((oa-al)[...,None]))/np.maximum(oa,1e-4)[...,None]
    im=(np.dstack([C,oa])*255).round().astype(np.uint8); im=cv2.resize(im,(256,256),interpolation=cv2.INTER_AREA)
    cv2.imwrite(f'{GAME}/{n}.webp',im,[cv2.IMWRITE_WEBP_QUALITY,92])
