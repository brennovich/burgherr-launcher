import struct
import sys

source, target = sys.argv[1], sys.argv[2]
with open(source, "rb") as file:
    png = file.read()

if png[:8] != b"\x89PNG\r\n\x1a\n" or png[12:16] != b"IHDR":
    sys.exit(f"{source}: not a PNG")
width, height = struct.unpack(">II", png[16:24])
if width != height or width > 256:
    sys.exit(f"{source}: expected a square PNG up to 256 px, got {width}x{height}")

# An ICO entry stores 256 px as 0.
size = width % 256
header = struct.pack("<HHH", 0, 1, 1)
entry = struct.pack("<BBBBHHII", size, size, 0, 0, 1, 32, len(png), 6 + 16)
with open(target, "wb") as file:
    file.write(header + entry + png)
