// Uso: swift marca/rasterizar.swift entrada.svg salida.png 1024  — PNG sin alfa (lo pide App Store Connect).
import AppKit
let a = CommandLine.arguments
let lado = Int(a[3]) ?? 1024
guard let img = NSImage(contentsOf: URL(fileURLWithPath: a[1])) else { fatalError("no pude leer el SVG") }
let cs = CGColorSpace(name: CGColorSpace.sRGB)!
let ctx = CGContext(data: nil, width: lado, height: lado, bitsPerComponent: 8, bytesPerRow: 0, space: cs,
                    bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
NSGraphicsContext.current = NSGraphicsContext(cgContext: ctx, flipped: false)
img.draw(in: NSRect(x: 0, y: 0, width: lado, height: lado))
let rep = NSBitmapImageRep(cgImage: ctx.makeImage()!)
try! rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: a[2]))
