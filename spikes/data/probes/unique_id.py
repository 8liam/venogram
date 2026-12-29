import ctypes as C,struct,os,collections,subprocess,re
L=C.CDLL('/usr/lib/libSystem.B.dylib',use_errno=True);L.proc_pidinfo.argtypes=[C.c_int,C.c_int,C.c_uint64,C.c_void_p,C.c_int]
n=L.proc_listallpids(None,0);b=(C.c_int*(n+500))();n=L.proc_listallpids(b,C.sizeof(b));c=collections.Counter();me=os.getuid();ids=[]
for p in b[:n]:
    s=C.create_string_buffer(64);L.proc_pidinfo(p,13,0,s,64);k='mine' if struct.unpack_from('<I',s,36)[0]==me else 'other'
    s=C.create_string_buffer(56);r=L.proc_pidinfo(p,17,0,s,56);c[(k,r)]+=1
    if r==56: ids.append(struct.unpack_from('<Q',s,16)[0])
print('flavor 17',dict(c),'distinct uniqueid',len(set(ids)),'max uniqueid',max(ids),'max pid',max(b[:n]))
