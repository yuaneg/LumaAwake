import Carbon.HIToolbox
import Combine
import SwiftUI
import AppKit

final class Session: ObservableObject {
    @Published var left = 0
    @Published var minutes = 60
    @Published var checking = false
    @Published var source = "Battery Power"
    @Published var rows = [Policy]()
    @Published var error = false
    private let power = Assertions()
    private var end = Date()
    private var next = Date()
    private var timer: Timer?
    @Published private(set) var active = false
    var unlimited: Bool { minutes == 0 }
    init() {
        DistributedNotificationCenter.default().addObserver(self, selector:#selector(stop),
            name:Notification.Name("com.apple.screenIsLocked"), object:nil)
        NSWorkspace.shared.notificationCenter.addObserver(self, selector:#selector(stop),
            name:NSWorkspace.willSleepNotification, object:nil)
    }
    func start() {
        stop()
        error = !power.start()
        guard !error else { return }
        active = true
        left = minutes * 60
        end = Date().addingTimeInterval(Double(left))
        next = Date().addingTimeInterval(30)
        let t = Timer(timeInterval:unlimited ? 30 : 1,repeats:true) { [weak self] _ in self?.tick() }
        timer = t
        RunLoop.main.add(t,forMode:.common)
    }
    func tick() {
        guard active else { return }
        if !unlimited {
            let remaining = Int(ceil(end.timeIntervalSinceNow))
            guard remaining > 0 else { stop(); return }
            left = remaining
        }
        if unlimited || Date() >= next {
            guard power.refresh() else { error = true; stop(); return }
            next = Date().addingTimeInterval(30)
        }
    }
    @objc func stop() {
        timer?.invalidate()
        timer = nil
        power.stop()
        active = false
        left = 0
    }
}

final class FloatingPanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override func cancelOperation(_ sender:Any?) { orderOut(nil) }
}

@main
final class Luma: NSObject, NSApplicationDelegate, NSWindowDelegate {
    static let shared = Luma()
    private let session = Session()
    private var item: NSStatusItem!
    private var window: FloatingPanel!
    private var hotKey: EventHotKeyRef?
    private var observation: AnyCancellable?

    static func main() {
        let app = NSApplication.shared
        app.delegate = shared
        app.run()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        UserDefaults.standard.register(defaults:["NSStatusItem Preferred Position LumaAwake":283])
        item = NSStatusBar.system.statusItem(withLength:NSStatusItem.squareLength)
        item.autosaveName = "LumaAwake"
        item.isVisible = true
        item.button?.target = self
        item.button?.action = #selector(fromBar)
        observation = session.$active.sink { [weak self] active in
            let icon = NSImage(systemSymbolName:active ? "sun.max.fill" : "sun.max",
                               accessibilityDescription:"临时常亮")
            icon?.isTemplate = true
            self?.item.button?.image = icon
        }
        window = FloatingPanel(contentRect:.zero, styleMask:[.borderless,.nonactivatingPanel],
                         backing:.buffered, defer:false)
        window.level = .popUpMenu
        window.isOpaque = false
        window.backgroundColor = .clear
        window.hasShadow = true
        window.collectionBehavior = [.moveToActiveSpace,.fullScreenAuxiliary]
        window.delegate = self
        window.isReleasedWhenClosed = false
        let view = NSHostingView(rootView: Panel(s:session)
            .background(.regularMaterial,in:RoundedRectangle(cornerRadius:18))
            .fixedSize())
        window.contentView = view
        window.setContentSize(view.fittingSize)
        var event = EventTypeSpec(eventClass:OSType(kEventClassKeyboard),eventKind:UInt32(kEventHotKeyPressed))
        let installed = InstallEventHandler(GetApplicationEventTarget(), { _,_,_ in
            DispatchQueue.main.async { Luma.shared.toggle() }
            return noErr
        },1,&event,nil,nil)
        if installed == noErr {
            RegisterEventHotKey(UInt32(kVK_ANSI_L),UInt32(controlKey | optionKey | cmdKey),
                EventHotKeyID(signature:0x4c554d41,id:1),GetApplicationEventTarget(),0,&hotKey)
        }
        item.button?.toolTip = hotKey == nil ? "临时常亮" : "临时常亮  ⌃⌥⌘L"
    }

    func applicationShouldHandleReopen(_ sender:NSApplication,hasVisibleWindows flag:Bool) -> Bool {
        show()
        return false
    }

    @objc private func fromBar() {
        if window.isVisible { window.orderOut(nil); return }
        show(anchor:item.button?.window?.frame)
    }

    private func toggle() {
        if window.isVisible { window.orderOut(nil) } else { show() }
    }

    private func show(anchor:NSRect? = nil) {
        guard let window else { return }
        let screen = NSScreen.screens.first { $0.frame.contains(NSEvent.mouseLocation) } ?? NSScreen.main
        guard let area = screen?.visibleFrame else { return }
        let size = window.contentView!.fittingSize
        let x = (anchor?.midX ?? area.midX) - size.width/2
        let top = anchor.map { $0.minY - 5 } ?? (area.midY + size.height/2)
        window.setFrame(NSRect(x:max(area.minX,min(x,area.maxX-size.width)),
            y:max(area.minY,top-size.height),width:size.width,height:size.height),display:true)
        window.makeKeyAndOrderFront(nil)
    }
    func windowDidResignKey(_ notification:Notification) { window.orderOut(nil) }
    func applicationWillTerminate(_ notification:Notification) {
        session.stop()
        if let hotKey { UnregisterEventHotKey(hotKey) }
    }
}

struct Panel: View {
    @ObservedObject var s: Session
    let accent = Color(red:0.12,green:0.42,blue:0.89)
    var body: some View {
        VStack(spacing:15) {
            HStack {
                Image(systemName:"sun.max.fill").foregroundStyle(.orange).font(.title2)
                Text("临时常亮").font(.headline)
                Spacer()
                Button { s.stop(); NSApp.terminate(nil) } label: {
                    Image(systemName:"power").padding(5)
                }.buttonStyle(.plain).help("停止并退出")
            }
            Picker("",selection:$s.checking) {
                Text("常亮计时").tag(false)
                Text("电源检查").tag(true)
            }.labelsHidden().pickerStyle(.segmented)
            if s.checking { audit } else { controls }
        }.padding(18).frame(width:358).tint(accent)
    }
    @ViewBuilder var controls: some View {
        let seconds = s.active ? s.left : s.minutes * 60
        VStack(spacing:9) {
            Label(s.active ? "正在保持唤醒" : "计划时长",systemImage:s.active ? "bolt.fill" : "clock")
                .font(.callout.weight(.medium)).foregroundStyle(.white.opacity(0.86))
            Text(s.unlimited ? "∞ 永久" : String(format:"%02d:%02d:%02d",seconds/3600,seconds/60%60,seconds%60))
                .font(.system(size:42,weight:.medium,design:.rounded)).monospacedDigit()
            if s.active && !s.unlimited {
                ProgressView(value:Double(s.left)/Double(s.minutes*60)).tint(.white)
            }
        }.foregroundStyle(.white).padding(18).frame(maxWidth:.infinity)
            .background(LinearGradient(colors:[Color(red:0.09,green:0.16,blue:0.34),accent],startPoint:.topLeading,endPoint:.bottomTrailing),in:RoundedRectangle(cornerRadius:16))
        if !s.active {
            LazyVGrid(columns:Array(repeating:GridItem(.flexible()),count:3),spacing:8) {
                ForEach([15,30,60,120,240,480],id:\.self) { m in
                    Button { s.minutes = m } label: {
                        Text(m < 60 ? "\(m) 分钟" : "\(m/60) 小时")
                            .frame(maxWidth:.infinity).padding(.vertical,9)
                            .foregroundStyle(m == s.minutes ? Color.white : .primary)
                            .background(m == s.minutes ? accent : Color.secondary.opacity(0.1),in:RoundedRectangle(cornerRadius:9))
                    }.buttonStyle(.plain)
                }
            }
            Button { s.minutes = 0 } label: {
                Label("永久", systemImage:"infinity")
                    .frame(maxWidth:.infinity).padding(.vertical,9)
                    .foregroundStyle(s.unlimited ? Color.white : .primary)
                    .background(s.unlimited ? accent : Color.secondary.opacity(0.1),in:RoundedRectangle(cornerRadius:9))
            }.buttonStyle(.plain)
        }
        Button { s.active ? s.stop() : s.start() } label: {
            Label(s.active ? "停止常亮" : "开始常亮",systemImage:s.active ? "stop.fill" : "play.fill")
                .frame(maxWidth:.infinity).padding(.vertical,4)
        }.buttonStyle(.borderedProminent).controlSize(.large)
        Text(s.error ? "唤醒请求失败，已停止" : s.unlimited ? "不限时 · 手动停止、锁屏或退出后结束" : "到时或锁屏后停止 · 不修改系统设置")
            .font(.caption).foregroundColor(s.error ? .red : .secondary)
    }
    @ViewBuilder var audit: some View {
        let count = s.rows.filter { $0.matches == false }.count
        let known = s.rows.filter { $0.matches != nil }.count
        HStack {
            Picker("",selection:$s.source) {
                Text("电池供电").tag("Battery Power")
                Text("连接电源").tag("AC Power")
            }.labelsHidden().frame(width:120)
            Spacer()
            Text("已比对 \(known) 项 · \(count) 项不同").font(.caption)
            Button { reload() } label: { Image(systemName:"arrow.clockwise") }.buttonStyle(.plain).help("重新读取")
        }.onAppear { reload() }.onChange(of:s.source) { _ in reload() }
        HStack {
            Text("策略"); Spacer()
            Text("当前").frame(width:86)
            Text("本机默认").frame(width:86)
        }.font(.caption).foregroundStyle(.secondary)
        ScrollView {
            VStack(spacing:0) {
                ForEach(s.rows) { row in
                    HStack {
                        Circle().fill(row.matches == nil ? Color.gray : row.matches == true ? .green : .orange).frame(width:6,height:6)
                        Text(row.id)
                        Spacer(minLength:0)
                        Text(row.value ?? "未读取").frame(width:86)
                        Text(row.standard ?? "未读取").frame(width:86)
                    }.font(.system(size:12)).padding(.vertical,8)
                    Divider()
                }
            }
        }.frame(height:295)
        Text(known == 0 ? "系统未提供可比对的数据" : "绿色为默认 · 橙色为不同 · 灰色为无法比对")
            .font(.caption).foregroundStyle(.secondary)
    }
    func reload() { s.rows = Policy.read(s.source) }
}
