import AppKit

func draw(_ size: Int, _ path: String) throws {
    let bitmap = NSBitmapImageRep(bitmapDataPlanes:nil,pixelsWide:size,pixelsHigh:size,bitsPerSample:8,samplesPerPixel:4,hasAlpha:true,isPlanar:false,colorSpaceName:.deviceRGB,bytesPerRow:0,bitsPerPixel:0)!
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep:bitmap)!
    let ctx = NSGraphicsContext.current!.cgContext
    ctx.scaleBy(x:CGFloat(size)/1024,y:CGFloat(size)/1024)
    func color(_ rgb:Int) -> NSColor {
        NSColor(srgbRed:CGFloat(rgb>>16)/255,green:CGFloat(rgb>>8&255)/255,blue:CGFloat(rgb&255)/255,alpha:1)
    }
    let plate = NSBezierPath(roundedRect:NSRect(x:100,y:100,width:824,height:824),xRadius:191,yRadius:191)
    ctx.saveGState()
    ctx.setShadow(offset:CGSize(width:0,height:-17),blur:28,color:color(0x071549).withAlphaComponent(0.35).cgColor)
    color(0x192e82).setFill()
    plate.fill()
    ctx.restoreGState()
    NSGradient(colors:[0x549eff,0x2456db,0x11216e].map(color))!.draw(in:plate,angle:-65)
    NSColor.white.withAlphaComponent(0.32).setStroke()
    plate.lineWidth=5
    plate.stroke()
    ctx.translateBy(x:512,y:512)
    let sun = NSBezierPath(ovalIn:NSRect(x:-203,y:-203,width:406,height:406))
    for i in 0..<8 {
        let angle = Double(i)*Double.pi/4
        let ray = NSBezierPath(roundedRect:NSRect(x:-27,y:251,width:54,height:90),xRadius:27,yRadius:27)
        ray.transform(using:AffineTransform(rotationByRadians:angle))
        sun.append(ray)
    }
    ctx.saveGState()
    ctx.setShadow(offset:CGSize(width:0,height:-10),blur:21,color:color(0x081039).withAlphaComponent(0.38).cgColor)
    color(0xffb120).setFill()
    sun.fill()
    ctx.restoreGState()
    NSGradient(colors:[0xff8d20,0xffd342,0xfff8b3].map(color))!.draw(in:sun,angle:85)
    let power = NSBezierPath()
    power.appendArc(withCenter:NSPoint(x:0,y:-10),radius:105,startAngle:133,endAngle:407)
    power.move(to:NSPoint(x:0,y:12))
    power.line(to:NSPoint(x:0,y:120))
    power.lineCapStyle = .round
    power.lineWidth = size <= 32 ? 58 : 48
    color(0x172f83).setStroke()
    power.stroke()
    NSGraphicsContext.current = nil
    try bitmap.representation(using:.png,properties:[:])!.write(to:URL(fileURLWithPath:path))
}
for n in [16,32,128,256,512] {
    try draw(n,"build/AppIcon.iconset/icon_\(n)x\(n).png")
    try draw(n*2,"build/AppIcon.iconset/icon_\(n)x\(n)@2x.png")
}
