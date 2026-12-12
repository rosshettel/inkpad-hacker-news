# Bounded ARMv7 ELF link step for the standalone launcher, using absolute relocations
# in the input object and dynamic GLOB_DAT slots for the device's shared libraries.
import struct as st
from pathlib import Path
pack=lambda fmt,*v: st.pack('<'+fmt,*v)
obj=Path('build/arm.o').read_bytes()
def get(fmt,i):return st.unpack_from('<'+fmt,obj,i)
sec=[get("10I",get("I",32)[0]+40*i) for i in range(get("H",48)[0])]
def data(i):return obj[sec[i][4]:sec[i][4]+sec[i][5]]
def name(i):return data(1)[i:].split(b'\0')[0].decode()
idx={name(s[0]):i for i,s in enumerate(sec)}
symbols=[(name(n),v,sh) for n,v,sz,inf,oth,sh in st.iter_unpack('<IIIBBH',data(idx['.symtab']))]
imports=[s for s,v,i in symbols if not i and s]
base=0x10000
buf=bytearray(0x140)
def add(b,align=4):
    buf.extend(bytes(-len(buf)%align))
    addr=len(buf)+base
    buf.extend(b)
    return addr
interp=b'/lib/ld-linux.so.3\0'
ia=add(interp)
libs=['libinkview.so','libQt6Quick.so.6','libQt6Qml.so.6','libQt6Gui.so.6','libQt6Core.so.6','libc.so.6']
strs=bytearray(1)
def string(s):
    n=len(strs)
    strs.extend(s.encode()+b'\0')
    return n
tags=[(1,string(lib)) for lib in libs]
syms=bytes(16)+b''.join(pack('IIIBBH',string(s),0,0,0x12,0,0) for s in imports)
# Single bucket, no exports.
count=len(imports)+1
hashes=pack('III',1,count,0)+bytes(count*4)
tables={}
def table(n,b):
    tables[n]=(add(b),len(b))
    return tables[n][0]
tags.extend([(4,table('.hash',hashes)),(5,table('.dynstr',strs)),(6,table('.dynsym',syms)),(10,len(strs)),(11,16)])
text=table('.text',data(idx['.text']))
addr={idx['.text']:text}
for key in ['.rodata.str1.1','.rodata.str2.2']:
    addr[idx[key]]=table(key,data(idx[key]))
got=base+4096
plt={}
for i,s in enumerate(imports):
    # ldr ip,[pc,#0] ; ldr pc,[ip] ; .word gotaddr
    plt[s]=add(pack('III',0xe59fc000,0xe59cf000,got+4*i))
tables['.plt']=(min(plt.values()),len(imports)*12)
rels=b''.join(pack('II',got+4*i,((i+1)<<8)|21) for i in range(len(imports)))
tags.extend([(17,table('.rel.dyn',rels)),(18,len(rels)),(19,8),(21,0),(0,0)])
for off,info in st.iter_unpack('<II',data(idx['.rel.text'])):
    s,v,sh=symbols[info>>8]
    a=addr[sh]+v if sh else plt[s]
    pos=text+off
    ins=st.unpack_from('<I',buf,pos-base)[0]
    r=info&255
    if r==28:
        assert ins==0xebfffffe
        ins=0xeb000000 | ((a-pos-8)//4 & 0xffffff)
    elif r==2:
        ins+=a
    elif r in (43,44):
        assert ins&0xf0fff==0
        v=(a>>(16 if r==44 else 0))&65535
        ins|=v&4095 | (v&0xf000)<<4
    else:raise ValueError(r)
    st.pack_into('<I',buf,pos-base,ins)
rx=len(buf)
assert rx<4096
buf.extend(bytes(4096-rx))
table('.got',bytes(4*len(imports)))
dyn=b''.join(pack('II',t,v) for t,v in tags)
da=table('.dynamic',dyn)
end=len(buf)
def ph(t,a,size,flags,align=4):return pack('8I',t,a-base,a,a,size,size,flags,align)
phdr=ph(6,base+52,7*32,4)+ph(3,ia,len(interp),4,1)+ph(1,base,rx,5,4096)+ph(1,got,end-4096,6,4096)+ph(2,da,len(dyn),6)+pack('8I',0x6474e551,0,0,0,0,0,6,16)+ph(0x6474e552,got,end-4096,4,1)
buf[52:52+len(phdr)]=phdr
names=b'\0'
headers=bytes(40)
def section(n,a,size,t,flags,link=0,info=0,ent=0):
    global names,headers
    headers+=pack('10I',len(names),t,flags,a if flags else 0,a-base,size,link,info,1 if t==3 else 4,ent)
    names+=n.encode()+b'\0'
section('.interp',ia,len(interp),1,2)
section('.hash',*tables['.hash'],5,2,4,0,4)
section('.dynstr',*tables['.dynstr'],3,2)
section('.dynsym',*tables['.dynsym'],11,2,3,1,16)
section('.text',*tables['.text'],1,6)
for n in ['.rodata.str1.1','.rodata.str2.2']:section(n,*tables[n],1,2)
section('.plt',*tables['.plt'],1,6)
section('.rel.dyn',*tables['.rel.dyn'],9,2,4,0,8)
section('.got',*tables['.got'],1,3)
section('.dynamic',*tables['.dynamic'],6,3,3,0,8)
section('.shstrtab',base+len(buf),len(names)+10,3,0)
add(names)
shoff=add(headers)-base
entry=text+next(v for s,v,i in symbols if s=='_start')
buf[:52]=b'\x7fELF\x01\x01\x01'+bytes(9)+pack('HHIIIIIHHHHHH',2,40,1,entry,52,shoff,0x05000200,52,32,7,40,len(headers)//40,12)
out=Path('build/HackerNews.app')
out.write_bytes(buf)
out.chmod(0o755)
