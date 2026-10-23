// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 SpringDesk contributors
import AppKit
let image = NSImage(size: NSSize(width: 512, height: 512))
image.lockFocus()
NSColor.clear.setFill(); NSRect(x: 0, y: 0, width: 512, height: 512).fill()
NSColor.black.setFill()
NSBezierPath(roundedRect: NSRect(x: 64,y: 160,width: 384,height: 256),xRadius: 28,yRadius: 28).fill()
NSColor.white.setFill()
NSBezierPath(roundedRect: NSRect(x: 90,y: 190,width: 332,height: 198),xRadius: 12,yRadius: 12).fill()
NSColor.black.setFill()
NSRect(x: 232,y: 100,width: 48,height: 64).fill()
NSBezierPath(roundedRect: NSRect(x: 160,y: 72,width: 192,height: 30),xRadius: 10,yRadius: 10).fill()
NSRect(x: 126,y: 226,width: 54,height: 126).fill()
NSRect(x: 198,y: 226,width: 54,height: 90).fill()
image.unlockFocus()
let rep = NSBitmapImageRep(data: image.tiffRepresentation!)!
try rep.representation(using: .png, properties: [:])!.write(to: URL(fileURLWithPath: "Resources/Brand/logo.png"))
