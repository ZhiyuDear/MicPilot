import Cocoa
import CoreAudio
import AVFoundation

let system = AudioObjectID(kAudioObjectSystemObject)
func prop(_ id: UInt32, _ key: UInt32) -> [UInt32] {
    var addr = AudioObjectPropertyAddress(mSelector:key,mScope:kAudioObjectPropertyScopeGlobal,mElement:0)
    var size: UInt32 = 0
    guard AudioObjectGetPropertyDataSize(id,&addr,0,nil,&size)==0, size>=4 else{return []}
    var v = [UInt32](repeating:0,count:Int(size/4))
    let err = v.withUnsafeMutableBytes { AudioObjectGetPropertyData(id,&addr,0,nil,&size,$0.baseAddress!) }
    return err==0 ? v : []
}
func str(_ id:UInt32,_ key:UInt32)->String {
    var addr = AudioObjectPropertyAddress(mSelector:key,mScope:kAudioObjectPropertyScopeGlobal,mElement:0)
    var ref: Unmanaged<CFString>?
    var n = UInt32(MemoryLayout.size(ofValue: ref))
    guard AudioObjectGetPropertyData(id,&addr,0,nil,&n,&ref)==0 else{return ""}
    return (ref?.takeRetainedValue() as String?) ?? ""
}
func playing()->Bool {
    for id in prop(system,kAudioHardwarePropertyProcessObjectList) {
        guard prop(id,kAudioProcessPropertyIsRunningOutput).first == 1 else{continue}
        let b=str(id,kAudioProcessPropertyBundleID)
        if ["com.apple.audio.coreaudiod","com.apple.systemuiserver","com.apple.notificationcenterui"].contains(b){continue}
        if prop(id,kAudioProcessPropertyPID).first == UInt32(getpid()){continue}
        return true
    }
    return false
}
struct Input {
    let uid: String
    let name: String
    init?(_ transport: UInt32, _ uid: String, _ name: String) {
        guard !uid.isEmpty, transport == kAudioDeviceTransportTypeBluetooth ||
                transport == kAudioDeviceTransportTypeBluetoothLE else { return nil }
        self.uid = uid
        self.name = name.isEmpty ? "蓝牙麦克风" : name
    }
    static func current() -> Input? {
        guard let id = prop(system,kAudioHardwarePropertyDefaultInputDevice).first, id != 0,
              let transport = prop(id,kAudioDevicePropertyTransportType).first else { return nil }
        return Input(transport, str(id,kAudioDevicePropertyDeviceUID), str(id,kAudioObjectPropertyName))
    }
}
struct Gate {
    var on=false, hits=0, quiet=0
    mutating func step(_ active:Bool) {
        hits=active ? min(3,hits+1) : 0
        quiet=active ? 0 : min(12,quiet+1)
        if hits>=3 {on=true}
        if quiet>=12 {on=false}
    }
}
if CommandLine.arguments.contains("--test"){
    var g=Gate()
    for _ in 0..<2 {g.step(true)}
    precondition(!g.on)
    g.step(true); precondition(g.on)
    for _ in 0..<11 {g.step(false)}
    precondition(g.on); g.step(false); precondition(!g.on)
    let first = Input(kAudioDeviceTransportTypeBluetooth,"one","Headset")
    let second = Input(kAudioDeviceTransportTypeBluetoothLE,"two","Headset")
    precondition(first != nil && second != nil && first?.uid != second?.uid)
    precondition(Input(kAudioDeviceTransportTypeUSB,"usb","AirPods") == nil)
    precondition(Input(kAudioDeviceTransportTypeBuiltIn,"int","Internal") == nil)
    precondition(Input(kAudioDeviceTransportTypeBluetooth,"","Unknown") == nil)
    print("Gate and input checks OK")
    exit(0)
}
final class Keeper:NSObject,AVCaptureAudioDataOutputSampleBufferDelegate {
    let queue=DispatchQueue(label:"local.MicPilot.capture")
    var session:AVCaptureSession?
    var uid=""
    var last=0.0
    var start=0.0
    var retry=0.0
    var message=""
    func captureOutput(_ output: AVCaptureOutput,didOutput sampleBuffer: CMSampleBuffer,from connection: AVCaptureConnection){
        last=ProcessInfo.processInfo.systemUptime
    }
    func apply(_ input:Input?,_ idle:String){
        let target = input?.uid
        let t=ProcessInfo.processInfo.systemUptime
        if session != nil && (target != uid || t-max(start,last)>5) {
            if let s=session {
                for o in s.outputs {s.removeOutput(o)}
                for i in s.inputs {s.removeInput(i)}
                s.stopRunning()
            }
            session=nil
            uid=""
        }
        guard let target=target, let input=input else {update(idle,"music.note");return}
        if session==nil {
            guard t>=retry else{return}
            retry=t+3
            guard let d=AVCaptureDevice.default(for:.audio),d.uniqueID==target,
                let i=try? AVCaptureDeviceInput(device:d) else {update("等待耳机音频连接","mic.slash");return}
            let s=AVCaptureSession(),o=AVCaptureAudioDataOutput()
            o.setSampleBufferDelegate(self,queue:queue)
            guard s.canAddInput(i) else {update("无法连接输入","mic.slash");return}
            s.addInput(i)
            guard s.canAddOutput(o) else {update("音频初始化失败","mic.slash");return}
            s.addOutput(o)
            session=s; uid=target; last=0; start=t
            s.startRunning()
        }
        if last>0 && t-last<2 {update("语音就绪 · \(input.name)","mic.fill")}
        else {update("正在连接麦克风…","mic")}
    }
    func update(_ text:String,_ symbol:String){
        if text==message{return}
        message=text
        DispatchQueue.main.async {controller.show(text,symbol)}
    }
}
final class Controller:NSObject,NSApplicationDelegate {
    var item:NSStatusItem!
    let info=NSMenuItem(title:"正在检测…",action:nil,keyEquivalent:"")
    let keeper=Keeper()
    var gate=Gate(), paused=false
    var timer:Timer?
    func applicationDidFinishLaunching(_ n:Notification){
        item=NSStatusBar.system.statusItem(withLength:NSStatusItem.squareLength)
        let m=NSMenu()
        m.addItem(info)
        m.addItem(withTitle:"自动跟随系统默认蓝牙输入",action:nil,keyEquivalent:"")
        m.addItem(.separator())
        for (name,fn) in [("暂停保活",#selector(toggle(_:))),("麦克风权限…",#selector(settings)),("退出 MicPilot",#selector(quit))] {
            m.addItem(withTitle:name,action:fn,keyEquivalent:"").target=self
        }
        item.menu=m
        show("正在检测…","mic")
        if AVCaptureDevice.authorizationStatus(for:.audio) == .notDetermined {
            AVCaptureDevice.requestAccess(for:.audio){_ in }
        }
        timer=Timer(timeInterval:0.5,repeats:true){[weak self] _ in self?.tick()}
        RunLoop.main.add(timer!,forMode:.common)
        tick()
    }
    func tick(){
        let permit=AVCaptureDevice.authorizationStatus(for:.audio) == .authorized
        let hold=paused
        keeper.queue.async { [self] in
            gate.step(playing())
            let id=Input.current()
            let idle = hold ? "保活已暂停" : !permit ? "等待麦克风授权" : id==nil ? "等待蓝牙麦克风成为默认输入" : gate.on ? "播放中 · 已释放麦克风" : ""
            keeper.apply(idle.isEmpty ? id:nil,idle)
        }
    }
    func show(_ text:String,_ symbol:String){
        info.title=text
        item.button?.toolTip="MicPilot · "+text
        let icon = symbol=="music.note" && !text.contains("播放中") ? "mic.slash" : symbol
        item.button?.image=NSImage(systemSymbolName:icon,accessibilityDescription:text)
    }
    @objc func toggle(_ sender:NSMenuItem){
        paused.toggle(); sender.title=paused ? "恢复自动保活" : "暂停保活";tick()
    }
    @objc func settings(){NSWorkspace.shared.open(URL(string:"x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone")!)}
    @objc func quit(){NSApp.terminate(nil)}
}
let app=NSApplication.shared
let controller=Controller()
app.delegate=controller
app.run()
