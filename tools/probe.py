"""Read-only x64 diagnostic. No callbacks, hooks, file output or cursor sampling."""
import ctypes as c
from ctypes import wintypes as w
import sys, time
u=c.WinDLL('user32',use_last_error=True)
hid=c.WinDLL('hid')
ptr=c.c_void_p
U=c.c_uint
H=c.c_ushort
ref=c.byref
buf=c.create_string_buffer
u.CreateWindowExW.restype=ptr
u.GetRawInputData.argtypes=[ptr,U,ptr,ptr,U]
hwnd=ptr(u.CreateWindowExW(0,'STATIC','Tactora probe',0,0,0,0,0,ptr(-3),None,None,None))
n=U()
u.GetRawInputDeviceList(None,ref(n),16)
devices=(c.c_uint64*(n.value*2))()
u.GetRawInputDeviceList(devices,ref(n),16)
pads={}
for handle in devices[::2]:
 info=(U*8)(32)
 size=U(32)
 u.GetRawInputDeviceInfoW(ptr(handle),0x2000000b,info,ref(size))
 if info[1]!=2 or info[5]!=0x5000d:continue
 size=U()
 u.GetRawInputDeviceInfoW(ptr(handle),0x20000005,None,ref(size))
 if not size.value:continue
 ppd=buf(size.value)
 u.GetRawInputDeviceInfoW(ptr(handle),0x20000005,ppd,ref(size))
 caps=(H*32)()
 hid.HidP_GetCaps(ppd,caps)
 print('Touchpad VID/PID',info[2:4],'report',caps[2],'value caps',caps[24])
 length=H(caps[24])
 vals=buf(72*length.value)
 hid.HidP_GetValueCaps(0,vals,ref(length),ppd)
 axes={}
 for i in range(length.value):
  v=(H*36).from_buffer(vals,i*72)
  if v[0]==1 and v[28] in [48,49]:
   a,b=(c.c_long*2).from_buffer(vals,i*72+40)
   axes.setdefault(v[3],{})[v[28]]=(a,b)
 print('X/Y logical ranges by collection',axes)
 if axes:pads[handle]=(ppd,axes,caps[2])
rid=(c.c_uint64*2)(0x1000005000d,hwnd.value)
print('RIDEV_INPUTSINK =',u.RegisterRawInputDevices(rid,1,16),'ready',flush=True)
msg=w.MSG()
u.SetTimer(hwnd,1,int(sys.argv[1] if len(sys.argv)>1 else 60)*1000,None)
frames=valid=swipes=0
start=None
while u.GetMessageW(ref(msg),None,0,0)>0:
 if msg.message==0x113:break
 if msg.message==0xff:
  frames+=1
  sz=U()
  u.GetRawInputData(msg.lParam,0x10000003,None,ref(sz),24)
  raw=buf(sz.value)
  u.GetRawInputData(msg.lParam,0x10000003,raw,ref(sz),24)
  h=c.c_uint64.from_buffer(raw,8).value
  if h==0 and len(pads)==1:h=next(iter(pads))
  if h in pads:
   ppd,axes,size=pads[h]
   link=next(iter(axes))
   if size!=U.from_buffer(raw,24).value:continue
   report=ref(raw,32)
   usages=(H*32)()
   count=U(32)
   hid.HidP_GetUsages(0,13,link,usages,ref(count),ppd,report,size)
   if 0x42 not in usages or 0x47 not in usages:
    start=None
    continue
   xy=[]
   for usage in (48,49):
    v=U()
    if hid.HidP_GetUsageValue(0,1,link,usage,ref(v),ppd,report,size)!=0x110000:break
    lo,hi=axes[link][usage]
    xy.append((v.value-lo)/(hi-lo))
   if len(xy)!=2:continue
   valid+=1
   x,y=xy
   if start is None:start=(x,y)
   if start and start!=True:
    a,b=start
    dx,dy=x-a,y-b
    if max(abs(dx),abs(dy))>.07:
     zone='left' if a<.1 else 'right' if a>.9 else 'top' if b<.1 else 'bottom' if b>.9 else 'center'
     direction=('up' if dy<0 else 'down') if abs(dy)>abs(dx) else ('left' if dx<0 else 'right')
     swipes+=1
     if swipes<=8:print('Background swipe',zone,direction,flush=True)
     start=True
 u.DispatchMessageW(ref(msg))
print('Raw frames',frames,'valid positions',valid,'swipes',swipes)

