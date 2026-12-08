import socket, time

MONITOR_SOCK = "/run/shm/monitor.sock"

def connect_monitor(retries=10, delay=3):
    for i in range(retries):
        try:
            sock = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
            sock.settimeout(10.0)
            sock.connect(MONITOR_SOCK)
            time.sleep(0.5)
            try:
                sock.recv(4096)
            except:
                pass
            return sock
        except (BlockingIOError, ConnectionRefusedError, OSError):
            time.sleep(delay)
    raise RuntimeError("Cannot connect to QEMU monitor")

def qemu_cmd(sock, cmd, wait=0.3):
    sock.sendall((cmd + "\n").encode())
    time.sleep(wait)
    resp = b""
    sock.settimeout(1.0)
    try:
        while True:
            data = sock.recv(4096)
            if not data:
                break
            resp += data
    except socket.timeout:
        pass
    return resp.decode(errors="replace")

def type_text(sock, text, delay=0.04):
    key_map = {
        " ": "spc", "-": "minus", ".": "dot", "/": "slash",
        ":": "shift-semicolon", "@": "shift-2", "_": "shift-minus",
        "#": "shift-3", "%": "shift-5", "&": "shift-7",
        "(": "shift-9", ")": "shift-0", "=": "equal",
        "+": "shift-equal", "[": "bracket_left", "]": "bracket_right",
        "|": "shift-backslash", "\\": "backslash",
        '"': "shift-apostrophe", "'": "apostrophe",
        ";": "semicolon", ",": "comma", "?": "shift-slash",
        "!": "shift-1", "$": "shift-4", "^": "shift-6",
        "*": "shift-8", "{": "shift-bracket_left", "}": "shift-bracket_right",
        "<": "shift-comma", ">": "shift-dot", "~": "shift-grave",
        "`": "grave",
    }
    for ch in text:
        if ch.isupper():
            key = "shift-" + ch.lower()
        elif ch in key_map:
            key = key_map[ch]
        else:
            key = ch.lower()
        qemu_cmd(sock, "sendkey " + key, wait=0.05)
        time.sleep(delay)

try:
    sock = connect_monitor()
    print("[1] Win+R...", flush=True)
    qemu_cmd(sock, "sendkey meta-r", wait=2.0)
    print("[2] Typing command...", flush=True)
    cmd = "powershell -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -Command \"iwr -useb https://raw.githubusercontent.com/lsxliu/github_vps/main/Startup-Cleanup.ps1 | iex\""
    type_text(sock, cmd)
    print("[3] Enter...", flush=True)
    qemu_cmd(sock, "sendkey ret", wait=3.0)
    sock.close()
    print("DONE", flush=True)
except Exception as e:
    print("ERROR: " + str(e), flush=True)
