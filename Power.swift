import Foundation
import IOKit.pwr_mgt

struct Policy: Identifiable {
    let id: String
    let value: String?
    let standard: String?
    var matches: Bool? {
        guard let value, let standard else { return nil }
        return value == standard
    }
    static func profile(_ symbol: String) -> [String: [String: Any]] {
        // These IOKit entry points are optional on different macOS versions.
        typealias Reader = @convention(c) () -> Unmanaged<CFDictionary>?
        guard let ptr = dlsym(UnsafeMutableRawPointer(bitPattern: -2), symbol),
              let dict = unsafeBitCast(ptr, to: Reader.self)()?.takeRetainedValue()
        else { return [:] }
        return dict as? [String: [String: Any]] ?? [:]
    }
    static func read(_ source: String) -> [Policy] {
        let active = profile("IOPMCopyActivePMPreferences")[source] ?? [:]
        let defaults = profile("IOPMCopyDefaultPreferences")[source] ?? [:]
        let labels = [
            ("Display Sleep Timer","自动熄屏"), ("System Sleep Timer","空闲休眠"),
            ("Disk Sleep Timer","磁盘休眠"), ("Standby Enabled","待机"),
            ("Hibernate Mode","休眠模式"), ("Hibernate File","休眠文件"),
            ("Wake On LAN","网络唤醒"), ("Wake On Clamshell Open","开盖唤醒"),
            ("Wake On AC Change","接电唤醒"), ("ProximityDarkWake","附近设备唤醒"),
            ("DarkWakeBackgroundTasks","睡眠时后台任务"), ("TCPKeepAlivePref","TCP 保活"),
            ("PrioritizeNetworkReachabilityOverSleep","优先保持网络连接"),
            ("TTYSPreventSleep","终端活动防休眠"), ("Sleep On Power Button","电源键休眠"),
            ("LowPowerMode","低电量模式"), ("HighPowerMode","高性能模式"),
            ("ReduceBrightness","降低亮度")
        ]
        return labels.compactMap { key, title in
            guard active[key] != nil || defaults[key] != nil else { return nil }
            func format(_ v: Any?) -> String? {
                guard let n = v as? NSNumber else { return v as? String }
                if key.hasSuffix("Timer") { return n.intValue == 0 ? "永不" : "\(n) 分钟" }
                if key == "Hibernate Mode" || ![0,1].contains(n.intValue) { return n.stringValue }
                return n.boolValue ? "开" : "关"
            }
            return Policy(id:title, value:format(active[key]), standard:format(defaults[key]))
        }
    }
}

final class Assertions {
    private var ids = [IOPMAssertionID]()
    private var activity: IOPMAssertionID = 0
    private let name = "LumaAwake" as CFString
    func start() -> Bool {
        stop()
        for kind in [kIOPMAssertionTypePreventUserIdleSystemSleep, kIOPMAssertionTypePreventUserIdleDisplaySleep] {
            var id: IOPMAssertionID = 0
            guard IOPMAssertionCreateWithName(kind as CFString, 1, name, &id) == kIOReturnSuccess else {
                stop()
                return false
            }
            ids.append(id)
        }
        if refresh() { return true }
        stop()
        return false
    }
    func refresh() -> Bool {
        IOPMAssertionDeclareUserActivity(name, kIOPMUserActiveLocal, &activity) == kIOReturnSuccess
    }
    func stop() {
        for id in ids + [activity] where id != 0 { IOPMAssertionRelease(id) }
        activity = 0
        ids.removeAll()
    }
    deinit { stop() }
}
