import CoreGraphics
import Foundation

// Post synthetic keyboard input directly to a process (works while unfocused).
// usage: swift sendkeys.swift <pid> "key:holdMs,key:holdMs,..."
// keys: w a s d up down left right space; 'pause' waits without pressing.

let keyCodes: [String: CGKeyCode] = [
    "w": 13, "a": 0, "s": 1, "d": 2, "space": 49,
    "left": 123, "right": 124, "down": 125, "up": 126,
]

guard CommandLine.arguments.count >= 3, let pidInt = Int32(CommandLine.arguments[1]) else {
    FileHandle.standardError.write(
        "usage: sendkeys.swift <pid> <key:holdMs,...>\n".data(using: .utf8)!)
    exit(2)
}
let pid = pid_t(pidInt)
let src = CGEventSource(stateID: .hidSystemState)

for step in CommandLine.arguments[2].split(separator: ",") {
    let parts = step.split(separator: ":")
    let name = String(parts[0])
    let seconds = (parts.count > 1 ? Double(parts[1]) ?? 100 : 100) / 1000
    if name == "pause" {
        Thread.sleep(forTimeInterval: seconds)
        continue
    }
    guard let code = keyCodes[name] else {
        FileHandle.standardError.write("unknown key: \(name)\n".data(using: .utf8)!)
        continue
    }
    CGEvent(keyboardEventSource: src, virtualKey: code, keyDown: true)?.postToPid(pid)
    Thread.sleep(forTimeInterval: seconds)
    CGEvent(keyboardEventSource: src, virtualKey: code, keyDown: false)?.postToPid(pid)
    Thread.sleep(forTimeInterval: 0.05)
}
print("sent")
