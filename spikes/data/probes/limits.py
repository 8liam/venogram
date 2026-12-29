import ctypes as C, os, collections, struct, errno, time
L=C.CDLL('/usr/lib/libSystem.B.dylib',use_errno=True)
def call(f,*a):
    C.set_errno(0); r=f(*a); return r,errno.errorcode.get(C.get_errno(),0)
n=L.proc_listallpids(None,0); buf=(C.c_int*(n+500))(); n=L.proc_listallpids(buf,C.sizeof(buf)); pids=[p for p in buf[:n]]
print('pids',n)
B=C.create_string_buffer
L.proc_pidinfo.argtypes=[C.c_int,C.c_int,C.c_uint64,C.c_void_p,C.c_int]
L.proc_pid_rusage.argtypes=[C.c_int,C.c_int,C.c_void_p]
R=C.CDLL(None,use_errno=True)
try: resp=R.responsibility_get_pid_responsible_for_pid; resp.restype=C.c_int; print('resp ok')
except Exception as e: print('noresp',e); resp=None
me=os.getuid()
res=collections.defaultdict(collections.Counter)
uid={}
info={}
for p in pids:
    b=B(64); r=L.proc_pidinfo(p,13,0,b,64); 
    u=struct.unpack_from('<I',b,36)[0] if r==64 else None
    uid[p]=u
    k='mine' if u==me else ('root' if u==0 else 'other' if u is not None else 'none')
    res['SHORTBSD13'][(k,call(L.proc_pidinfo,p,13,0,b,64))]+=1
    for nm,fl,sz in [('TBSD3',3,136),('TASK4',4,96),('TASKALL2',2,232),('VNPATH9',9,2352)]:
        b=B(sz); res[nm][(k,call(L.proc_pidinfo,p,fl,0,b,sz))]+=1
    b=B(65536*2); r,e=call(L.proc_pidinfo,p,1,0,b,len(b)); res['LISTFDS1'][(k,'ok' if r>0 else (r,e))]+=1
    b=B(4096); r,e=call(L.proc_pidpath,p,b,4096); res['PIDPATH'][(k,'ok' if r>0 else (r,e))]+=1
    b=B(512); res['RUSAGEv4'][(k,call(L.proc_pid_rusage,p,4,b))]+=1
    mib=(C.c_int*3)(1,49,p); b=B(1<<20); sz=C.c_size_t(1<<20)
    r,e=call(L.sysctl,mib,3,b,C.byref(sz),None,C.c_size_t(0)); res['ARGS2'][(k,(r,e, 'len0' if sz.value==0 else ''))]+=1
    if resp:
        r,e=call(resp,p); res['RESP'][(k,'self' if r==p else 'diff' if r>0 else (r,e))]+=1
for a in res:
    print(a); 
    for k,v in sorted(res[a].items(),key=str): print('   ',k,v)
