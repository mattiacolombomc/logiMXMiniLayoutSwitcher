import Foundation
import IOKit
import IOKit.usb
import Carbon

// Disable output buffering
setbuf(stdout, nil)
setbuf(stderr, nil)

// Logitech USB Receiver identifiers
let LOGITECH_VENDOR_ID: Int = 1133    // 0x046D
let LOGITECH_PRODUCT_ID: Int = 50504  // 0xC548

// Keyboard layout identifiers
let BRITISH_LAYOUT = "com.apple.keylayout.British"
let ITALIAN_LAYOUT = "com.apple.keylayout.Italian-Pro"

class KeyboardLayoutSwitcher {

    func switchToLayout(_ layoutID: String) {
        guard let inputSources = TISCreateInputSourceList(nil, false)?.takeRetainedValue() as? [TISInputSource] else {
            print("Failed to get input sources")
            return
        }

        for source in inputSources {
            guard let sourceIDPtr = TISGetInputSourceProperty(source, kTISPropertyInputSourceID) else {
                continue
            }
            let sourceID = Unmanaged<CFString>.fromOpaque(sourceIDPtr).takeUnretainedValue() as String

            if sourceID == layoutID {
                let status = TISSelectInputSource(source)
                if status == noErr {
                    print("Switched to: \(layoutID)")
                } else {
                    print("Failed to switch to: \(layoutID), error: \(status)")
                }
                return
            }
        }
        print("Layout not found: \(layoutID)")
    }

    func isLogitechReceiverConnected() -> Bool {
        var iterator: io_iterator_t = 0
        let matchingDict = IOServiceMatching(kIOUSBDeviceClassName) as NSMutableDictionary
        matchingDict[kUSBVendorID] = LOGITECH_VENDOR_ID
        matchingDict[kUSBProductID] = LOGITECH_PRODUCT_ID

        let result = IOServiceGetMatchingServices(kIOMainPortDefault, matchingDict, &iterator)

        if result != KERN_SUCCESS {
            return false
        }

        let device = IOIteratorNext(iterator)
        IOObjectRelease(iterator)

        if device != 0 {
            IOObjectRelease(device)
            return true
        }
        return false
    }
}

class USBWatcher {
    private var addedIterator: io_iterator_t = 0
    private var removedIterator: io_iterator_t = 0
    private let notifyPort: IONotificationPortRef
    private let switcher = KeyboardLayoutSwitcher()

    init?() {
        guard let notifyPort = IONotificationPortCreate(kIOMainPortDefault) else {
            print("Failed to create notification port")
            return nil
        }
        self.notifyPort = notifyPort

        let runLoopSource = IONotificationPortGetRunLoopSource(notifyPort).takeUnretainedValue()
        CFRunLoopAddSource(CFRunLoopGetCurrent(), runLoopSource, .defaultMode)

        setupNotifications()

        // Check initial state
        if switcher.isLogitechReceiverConnected() {
            print("Logitech receiver already connected - switching to British")
            switcher.switchToLayout(BRITISH_LAYOUT)
        } else {
            print("Logitech receiver not connected - switching to Italian")
            switcher.switchToLayout(ITALIAN_LAYOUT)
        }
    }

    deinit {
        IONotificationPortDestroy(notifyPort)
    }

    private func setupNotifications() {
        let matchingDict = IOServiceMatching(kIOUSBDeviceClassName) as NSMutableDictionary
        matchingDict[kUSBVendorID] = LOGITECH_VENDOR_ID
        matchingDict[kUSBProductID] = LOGITECH_PRODUCT_ID

        let selfPtr = Unmanaged.passUnretained(self).toOpaque()

        // Watch for device additions
        let addCallback: IOServiceMatchingCallback = { (refcon, iterator) in
            let watcher = Unmanaged<USBWatcher>.fromOpaque(refcon!).takeUnretainedValue()
            watcher.deviceAdded(iterator: iterator)
        }

        // We need a separate matching dict for each notification
        let addMatchingDict = IOServiceMatching(kIOUSBDeviceClassName) as NSMutableDictionary
        addMatchingDict[kUSBVendorID] = LOGITECH_VENDOR_ID
        addMatchingDict[kUSBProductID] = LOGITECH_PRODUCT_ID

        var result = IOServiceAddMatchingNotification(
            notifyPort,
            kIOMatchedNotification,
            addMatchingDict,
            addCallback,
            selfPtr,
            &addedIterator
        )

        if result != KERN_SUCCESS {
            print("Failed to add matching notification: \(result)")
        }

        // Drain the iterator to arm the notification
        drainIterator(addedIterator)

        // Watch for device removals
        let removeCallback: IOServiceMatchingCallback = { (refcon, iterator) in
            let watcher = Unmanaged<USBWatcher>.fromOpaque(refcon!).takeUnretainedValue()
            watcher.deviceRemoved(iterator: iterator)
        }

        let removeMatchingDict = IOServiceMatching(kIOUSBDeviceClassName) as NSMutableDictionary
        removeMatchingDict[kUSBVendorID] = LOGITECH_VENDOR_ID
        removeMatchingDict[kUSBProductID] = LOGITECH_PRODUCT_ID

        result = IOServiceAddMatchingNotification(
            notifyPort,
            kIOTerminatedNotification,
            removeMatchingDict,
            removeCallback,
            selfPtr,
            &removedIterator
        )

        if result != KERN_SUCCESS {
            print("Failed to add termination notification: \(result)")
        }

        // Drain the iterator to arm the notification
        drainIterator(removedIterator)
    }

    private func drainIterator(_ iterator: io_iterator_t) {
        while case let device = IOIteratorNext(iterator), device != 0 {
            IOObjectRelease(device)
        }
    }

    func deviceAdded(iterator: io_iterator_t) {
        var hasDevice = false
        while case let device = IOIteratorNext(iterator), device != 0 {
            hasDevice = true
            IOObjectRelease(device)
        }

        if hasDevice {
            print("\n[USB] Logitech receiver connected - switching to British layout")
            switcher.switchToLayout(BRITISH_LAYOUT)
        }
    }

    func deviceRemoved(iterator: io_iterator_t) {
        var hasDevice = false
        while case let device = IOIteratorNext(iterator), device != 0 {
            hasDevice = true
            IOObjectRelease(device)
        }

        if hasDevice {
            print("\n[USB] Logitech receiver disconnected - switching to Italian layout")
            switcher.switchToLayout(ITALIAN_LAYOUT)
        }
    }
}

// Main
print("Logitech MX Keyboard Layout Switcher")
print("====================================")
print("Watching for Logitech USB Receiver (VendorID: \(LOGITECH_VENDOR_ID), ProductID: \(LOGITECH_PRODUCT_ID))")
print("  - Connected: British layout")
print("  - Disconnected: Italian-Pro layout")
print("")

guard let watcher = USBWatcher() else {
    print("Failed to initialize USB watcher")
    exit(1)
}

// Keep the watcher alive
withExtendedLifetime(watcher) {
    CFRunLoopRun()
}
