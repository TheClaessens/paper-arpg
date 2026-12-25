// Cuts a screen recording into the pictures of a Preview, for tools/make_preview.sh:
//   swift frames.swift <recording> <start s> <length s> <folder>
// 30 pictures a second, 784 x 440: the middle of the recording, with what falls outside that shape cut off.
import AVFoundation
import CoreImage

let arguments = CommandLine.arguments
guard arguments.count == 5, let start = Double(arguments[2]), let length = Double(arguments[3]) else {
	fatalError("Usage: frames.swift <recording> <start s> <length s> <folder>")
}
let size = CGSize(width: 784, height: 440)
let asset = AVURLAsset(url: URL(fileURLWithPath: arguments[1]))
let folder = URL(fileURLWithPath: arguments[4])
let duration = try await asset.load(.duration).seconds
let maker = AVAssetImageGenerator(asset: asset)
maker.appliesPreferredTrackTransform = true // a phone held sideways records upright pictures and a turn
maker.requestedTimeToleranceBefore = .zero
maker.requestedTimeToleranceAfter = .zero
let context = CIContext()
let colours = CGColorSpace(name: CGColorSpace.sRGB)!

var count = 0
for index in 0..<Int((min(length, duration - start) * 30).rounded(.down)) {
	let time = CMTime(seconds: start + Double(index) / 30, preferredTimescale: 600)
	let picture = CIImage(cgImage: try await maker.image(at: time).image)
	let scale = max(size.width / picture.extent.width, size.height / picture.extent.height)
	let scaled = picture.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
	let middle = CGRect(
		x: (scaled.extent.midX - size.width / 2).rounded(), y: (scaled.extent.midY - size.height / 2).rounded(),
		width: size.width, height: size.height)
	let file = folder.appendingPathComponent(String(format: "%04d.png", index))
	try context.writePNGRepresentation(
		of: scaled.cropped(to: middle), to: file, format: .RGBA8, colorSpace: colours)
	count += 1
}
guard count > 0 else { fatalError("Nothing to cut: the recording lasts \(duration) s") }
print("\(count) pictures")
