"""Two real Godot peers, with delay and loss on loopback only."""
import heapq, random, socket, subprocess, time, select, pathlib, sys
rng = random.Random(812)
base = float(sys.argv[1]) / 2000
host = ("127.0.0.1",7777)
s = socket.socket(socket.AF_INET,socket.SOCK_DGRAM)
s.bind(("127.0.0.1",17777))
queue = []
peer = None
counts = [0,0]
procs = []
start = time.monotonic()
try:
    for i in range(2):
        log = open(f"build/latency{i}.log","w")
        procs.append(subprocess.Popen(["godot","--headless","--max-fps","60","--script","res://tests/latency.gd","--"]+["--client"]*i, stdout=log,stderr=log,creationflags=subprocess.CREATE_NO_WINDOW))
        if not i: time.sleep(1)
    while time.monotonic()-start < 35 and any(p.poll() is None for p in procs):
        if select.select([s],[],[],.003)[0]:
            try: data,addr=s.recvfrom(65535)
            except ConnectionResetError: continue
            if addr!=host: peer=addr
            counts[int(addr!=host)] += len(data)
            if rng.random() >= .03:
                heapq.heappush(queue,(time.monotonic()+base*rng.uniform(.85,1.15),data,peer if addr==host else host))
        while queue and queue[0][0]<=time.monotonic():
            _,data,dest=heapq.heappop(queue)
            s.sendto(data,dest)
    print("UDP bytes host/client",counts)
finally:
    for p in procs:
        if p.poll() is None: p.terminate()
        p.wait()
    for i in range(2): print(pathlib.Path(f"build/latency{i}.log").read_text(errors="replace")[-650:])
sys.exit(int(any(p.returncode for p in procs)))

