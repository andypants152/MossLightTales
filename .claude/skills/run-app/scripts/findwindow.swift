import CoreGraphics
import Foundation

// Poll for the MossLightTales window and print "windowID x y w h".
// Works even when the window is on another Space (onscreen=false there,
// so we scan all windows, not just onscreen ones).
for _ in 0..<30 {
    // The app also owns thin helper windows (e.g. a screen-wide 39pt menu-bar
    // window), so collect candidates and keep the largest by area.
    var best: (area: Double, line: String)?
    if let list = CGWindowListCopyWindowInfo([.optionAll, .excludeDesktopElements],
                                             kCGNullWindowID) as? [[String: Any]] {
        for w in list {
            guard let owner = w[kCGWindowOwnerName as String] as? String,
                  owner == "MossLightTales",
                  let layer = w[kCGWindowLayer as String] as? Int, layer == 0,
                  let num = w[kCGWindowNumber as String] as? Int,
                  let bounds = w[kCGWindowBounds as String] as? [String: Any],
                  let width = bounds["Width"] as? Double, width > 300,
                  let height = bounds["Height"] as? Double, height > 200,
                  let x = bounds["X"] as? Double,
                  let y = bounds["Y"] as? Double
            else { continue }
            let line = "\(num) \(Int(x)) \(Int(y)) \(Int(width)) \(Int(height))"
            if best == nil || width * height > best!.area {
                best = (width * height, line)
            }
        }
    }
    if let best {
        print(best.line)
        exit(0)
    }
    Thread.sleep(forTimeInterval: 0.5)
}
FileHandle.standardError.write("window not found\n".data(using: .utf8)!)
exit(1)
