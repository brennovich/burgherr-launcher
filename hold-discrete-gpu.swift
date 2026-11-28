import Foundation
import OpenGL.GL

guard CommandLine.arguments.count == 2, let watchedPid = pid_t(CommandLine.arguments[1]) else {
    FileHandle.standardError.write("usage: hold-discrete-gpu <pid>\n".data(using: .utf8)!)
    exit(1)
}

// A pixel format without kCGLPFAAllowOfflineRenderers makes macOS switch the display to the discrete GPU
// until the process exits. MTLCreateSystemDefaultDevice from a command-line process does not switch it.
var attributes: [CGLPixelFormatAttribute] = [kCGLPFAAccelerated, CGLPixelFormatAttribute(0)]
var pixelFormat: CGLPixelFormatObj?
var formatCount: GLint = 0
CGLChoosePixelFormat(&attributes, &pixelFormat, &formatCount)

while kill(watchedPid, 0) == 0 {
    sleep(1)
}
