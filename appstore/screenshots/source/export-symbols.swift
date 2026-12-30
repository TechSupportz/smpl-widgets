//
//  export-symbols.swift
//  smpl-widgets
//

import AppKit
import Foundation

let args = Array(CommandLine.arguments.dropFirst())
guard args.count >= 2 else {
	fputs("Usage: swift export-symbols.swift <output-dir> <symbol-name>...\n", stderr)
	exit(1)
}

let outputDir = args[0]
let names = args.dropFirst()

for name in names {
	guard let img = NSImage(systemSymbolName: name, accessibilityDescription: nil) else {
		fputs("MISSING \(name)\n", stderr)
		continue
	}

	let cfg = NSImage.SymbolConfiguration(pointSize: 400, weight: .semibold)
	guard let configured = img.withSymbolConfiguration(cfg) else {
		continue
	}

	guard
		let rep = NSBitmapImageRep(
			bitmapDataPlanes: nil,
			pixelsWide: Int(configured.size.width * 2),
			pixelsHigh: Int(configured.size.height * 2),
			bitsPerSample: 8,
			samplesPerPixel: 4,
			hasAlpha: true,
			isPlanar: false,
			colorSpaceName: .deviceRGB,
			bytesPerRow: 0,
			bitsPerPixel: 0
		)
	else {
		continue
	}

	rep.size = configured.size
	NSGraphicsContext.saveGraphicsState()
	NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
	configured.draw(in: NSRect(origin: .zero, size: configured.size))
	NSGraphicsContext.restoreGraphicsState()

	let outURL = URL(fileURLWithPath: outputDir).appendingPathComponent("\(name).png")
	if let data = rep.representation(using: .png, properties: [:]) {
		try? data.write(to: outURL)
		print("ok", name, configured.size)
	}
}
