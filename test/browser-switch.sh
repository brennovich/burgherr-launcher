#!/bin/sh
app=$1
switch=$2
expectation=${3:-present}
port=${4:-9224}
"$app" --use-mock-keychain --enable-automation --url="data:text/html,<title>idle</title>" --remote-debugging-port="$port" > /dev/null 2>&1 &
pid=$!
trap 'kill $pid 2> /dev/null; wait $pid 2> /dev/null' EXIT
arguments=$(python3 -I - "$port" << 'PYTHON'
import base64, json, os, socket, struct, sys, time, urllib.request
port = int(sys.argv[1])
for _ in range(40):
    try:
        url = json.load(urllib.request.urlopen(f"http://127.0.0.1:{port}/json/version"))["webSocketDebuggerUrl"]
        break
    except OSError:
        time.sleep(0.5)
else:
    sys.exit("no DevTools endpoint")
path = url.split(f":{port}", 1)[1]
connection = socket.create_connection(("127.0.0.1", port))
key = base64.b64encode(os.urandom(16)).decode()
connection.sendall(f"GET {path} HTTP/1.1\r\nHost: 127.0.0.1:{port}\r\nUpgrade: websocket\r\nConnection: Upgrade\r\nSec-WebSocket-Key: {key}\r\nSec-WebSocket-Version: 13\r\n\r\n".encode())
response = connection.makefile("rb")
while response.readline() not in (b"\r\n", b""):
    pass
request = json.dumps({"id": 1, "method": "Browser.getBrowserCommandLine"}).encode()
mask = os.urandom(4)
connection.sendall(bytes([0x81, 0x80 | len(request)]) + mask + bytes(b ^ mask[i % 4] for i, b in enumerate(request)))
length = response.read(2)[1] & 0x7F
if length == 126:
    length = struct.unpack(">H", response.read(2))[0]
elif length == 127:
    length = struct.unpack(">Q", response.read(8))[0]
print("\n".join(json.loads(response.read(length))["result"]["arguments"]))
PYTHON
) || exit 1
if echo "$arguments" | grep -qxF -- "--$switch"; then found=present; else found=absent; fi
[ "$found" = "$expectation" ] || { echo "expected --$switch $expectation in the browser command line, found $found"; exit 1; }
echo "Browser switch: --$switch $found"
