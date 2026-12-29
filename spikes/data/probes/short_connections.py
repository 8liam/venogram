import socket,threading,time,os,subprocess,ctypes as C,struct,select,pty,re,sys
L=C.CDLL('/usr/lib/libSystem.B.dylib');L.proc_pidinfo.argtypes=[C.c_int,C.c_int,C.c_uint64,C.c_void_p,C.c_int]
me=os.getpid();N=60;LIFE=float(sys.argv[1]);GAP=.15
srv=socket.create_server(('127.0.0.1',0));port=srv.getsockname()[1]
def acc():
    while 1:
        c,_=srv.accept();threading.Timer(LIFE+.02,c.close).start()
threading.Thread(target=acc,daemon=True).start()
ports=set();done=[0]
def client():
    ts=[]
    for i in range(N):
        def one():
            c=socket.create_connection(('127.0.0.1',port));ports.add(c.getsockname()[1]);time.sleep(LIFE);c.close()
        t=threading.Thread(target=one);t.start();ts.append(t);time.sleep(GAP)
    [t.join() for t in ts];done[0]=1
def scan():
    b=C.create_string_buffer(1<<14);r=L.proc_pidinfo(me,1,0,b,len(b));o=set()
    for i in range(0,max(r,0),8):
        fd,t=struct.unpack_from('<iI',b,i)
        if t==2:
            s=C.create_string_buffer(792)
            if L.proc_pidfdinfo(me,fd,3,s,792)==792 and struct.unpack_from('<i',s,256)[0]==2 and struct.unpack_from('>H',s,264)[0]==port:o.add(struct.unpack_from('>H',s,268)[0])
    return o
seen={}
def poll(iv):
    seen[iv]=set()
    while not done[0]: seen[iv]|=scan();time.sleep(iv)
nt=set()
def net():
    pid,fd=pty.fork()
    if pid==0:os.execv('/usr/bin/nettop',['nettop','-L','0','-n','-x','-s','1','-m','tcp','-J','state'])
    buf=b''
    while not done[0]:
        if select.select([fd],[],[],.2)[0]:buf+=os.read(fd,1<<16)
    os.kill(pid,9);os.waitpid(pid,0)
    for m in re.finditer(rb'127\.0\.0\.1:(\d+)<->127\.0\.0\.1:%d'%port,buf):nt.add(int(m[1]))
T=[threading.Thread(target=poll,args=(i,)) for i in(.1,.25,.5,1.)]+[threading.Thread(target=net)]
[t.start() for t in T];time.sleep(1.2);client();[t.join() for t in T]
print('life ms',LIFE*1e3,'conns',len(ports),'seen by poll',{k:len(v&ports) for k,v in seen.items()},'nettop 1s',len(nt&ports))
