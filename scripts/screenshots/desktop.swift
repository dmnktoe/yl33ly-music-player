import ApplicationServices
import Cocoa

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data("\(message)\n".utf8))
    exit(1)
}

func holdRetinaDisplay() -> Never {
    let descriptor = CGVirtualDisplayDescriptor()
    descriptor.queue = .main
    descriptor.name = "Screenshots"
    descriptor.maxPixelsWide = 3840
    descriptor.maxPixelsHigh = 2400
    descriptor.sizeInMillimeters = CGSize(width: 600, height: 375)
    descriptor.productID = 0x3333
    descriptor.vendorID = 0x3333
    descriptor.serialNum = 1
    guard let display = CGVirtualDisplay(descriptor: descriptor) else { fail("No virtual display") }
    let settings = CGVirtualDisplaySettings()
    settings.hiDPI = 1
    settings.modes = [CGVirtualDisplayMode(width: 1920, height: 1200, refreshRate: 60)]
    guard display.apply(settings) else { fail("The virtual display refused its settings") }
    RunLoop.main.run(until: .now.addingTimeInterval(2))
    var configuration: CGDisplayConfigRef?
    CGBeginDisplayConfiguration(&configuration)
    let previous = CGMainDisplayID()
    CGConfigureDisplayOrigin(configuration, display.displayID, 0, 0)
    if previous != display.displayID { CGConfigureDisplayOrigin(configuration, previous, 1920, 0) }
    CGCompleteDisplayConfiguration(configuration, .forSession)
    RunLoop.main.run(until: .now.addingTimeInterval(2))
    for screen in NSScreen.screens { print(screen.localizedName, screen.frame, screen.backingScaleFactor) }
    print("ready")
    fflush(stdout)
    withExtendedLifetime(display) { RunLoop.main.run() }
    exit(0)
}

func attribute(_ element: AXUIElement, _ name: String) -> CFTypeRef? {
    var value: CFTypeRef?
    AXUIElementCopyAttributeValue(element, name as CFString, &value)
    return value
}

func splitter(in element: AXUIElement, depth: Int = 0) -> AXUIElement? {
    if attribute(element, kAXRoleAttribute) as? String == kAXSplitterRole { return element }
    guard depth < 8 else { return nil }
    for child in attribute(element, kAXChildrenAttribute) as? [AXUIElement] ?? [] {
        if let found = splitter(in: child, depth: depth + 1) { return found }
    }
    return nil
}

func arrange(pid: pid_t, width: Double, height: Double, sidebar: Double) {
    NSRunningApplication(processIdentifier: pid)?.activate()
    let app = AXUIElementCreateApplication(pid)
    guard let window = (attribute(app, kAXWindowsAttribute) as? [AXUIElement])?.first else {
        fail("No window, trusted for accessibility: \(AXIsProcessTrusted())")
    }
    var origin = CGPoint(x: 200, y: 120)
    var size = CGSize(width: width, height: height)
    AXUIElementSetAttributeValue(window, kAXPositionAttribute as CFString, AXValueCreate(.cgPoint, &origin)!)
    AXUIElementSetAttributeValue(window, kAXSizeAttribute as CFString, AXValueCreate(.cgSize, &size)!)
    if let handle = splitter(in: window) {
        let result = AXUIElementSetAttributeValue(handle, kAXValueAttribute as CFString, sidebar as CFNumber)
        FileHandle.standardError.write(Data("sidebar \(result.rawValue) \(attribute(handle, kAXValueAttribute) as Any)\n".utf8))
    } else {
        FileHandle.standardError.write(Data("no splitter\n".utf8))
    }
    CGWarpMouseCursorPosition(CGPoint(x: 1900, y: 1190))
    let windows = CGWindowListCopyWindowInfo([.optionOnScreenOnly], kCGNullWindowID) as? [[String: Any]] ?? []
    let own = windows.filter { $0[kCGWindowOwnerPID as String] as? pid_t == pid && $0[kCGWindowLayer as String] as? Int == 0 }
    func area(_ info: [String: Any]) -> Double {
        let bounds = info[kCGWindowBounds as String] as? [String: Double] ?? [:]
        return (bounds["Width"] ?? 0) * (bounds["Height"] ?? 0)
    }
    guard let largest = own.max(by: { area($0) < area($1) }), let id = largest[kCGWindowNumber as String] as? Int else {
        fail("No window on screen")
    }
    FileHandle.standardError.write(Data("\(largest[kCGWindowBounds as String] as Any)\n".utf8))
    print(id)
}

let arguments = CommandLine.arguments
switch arguments.dropFirst().first {
case "display":
    holdRetinaDisplay()
case "arrange":
    guard arguments.count == 6, let pid = pid_t(arguments[2]), let width = Double(arguments[3]),
          let height = Double(arguments[4]), let sidebar = Double(arguments[5]) else { fail("arrange pid width height sidebar") }
    arrange(pid: pid, width: width, height: height, sidebar: sidebar)
case "transparency":
    if NSWorkspace.shared.accessibilityDisplayShouldReduceTransparency { fail("Transparency is still reduced") }
default:
    fail("display | arrange | transparency")
}
