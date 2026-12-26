// Makes a video for a phone (H.264, .mp4) of the pictures in a folder, in the order of their names:
//   swift tools/video.swift <folder of .jpg> <out.mp4> [<frames a second>, 30 unless given]
// The pictures come from a script that saves each frame, see "To film play" in
// docs/agents/godot-conventions.md. There is no ffmpeg on the Mac, and this needs none.
import AppKit
import AVFoundation

let arguments = CommandLine.arguments
guard arguments.count >= 3, let names = try? FileManager.default.contentsOfDirectory(atPath: arguments[1]) else {
	print("Usage: swift tools/video.swift <folder of .jpg> <out.mp4> [<frames a second>]")
	exit(1)
}
let folder = URL(fileURLWithPath: arguments[1])
let out = URL(fileURLWithPath: arguments[2])
let rate = arguments.count > 3 ? Int32(arguments[3]) ?? 30 : 30
let bitRate = 1_350_000 // 45 seconds stay under 10 MB: a larger file has failed to upload

func picture(_ name: String) -> CGImage? {
	guard let source = CGImageSourceCreateWithURL(folder.appendingPathComponent(name) as CFURL, nil) else { return nil }
	return CGImageSourceCreateImageAtIndex(source, 0, nil)
}

let pictures = names.filter { $0.hasSuffix(".jpg") }.sorted()
guard let first = pictures.first.flatMap(picture) else {
	print("!! no .jpg in \(folder.path)")
	exit(1)
}
let width = first.width & ~1, height = first.height & ~1 // H.264 wants them even

try? FileManager.default.removeItem(at: out)
let writer = try AVAssetWriter(outputURL: out, fileType: .mp4)
writer.shouldOptimizeForNetworkUse = true
let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
	AVVideoCodecKey: AVVideoCodecType.h264, AVVideoWidthKey: width, AVVideoHeightKey: height,
	AVVideoCompressionPropertiesKey: [
		AVVideoAverageBitRateKey: bitRate, AVVideoProfileLevelKey: AVVideoProfileLevelH264HighAutoLevel,
	],
])
input.expectsMediaDataInRealTime = false
let frames = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: [
	kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA,
	kCVPixelBufferWidthKey as String: width, kCVPixelBufferHeightKey as String: height,
])
writer.add(input)
writer.startWriting()
writer.startSession(atSourceTime: .zero)

for (number, name) in pictures.enumerated() {
	autoreleasepool {
		guard let image = picture(name) else {
			print("!! \(name) is no picture")
			exit(1)
		}
		while !input.isReadyForMoreMediaData && writer.status == .writing { usleep(1000) }
		var made: CVPixelBuffer?
		CVPixelBufferPoolCreatePixelBuffer(nil, frames.pixelBufferPool!, &made)
		let buffer = made!
		CVPixelBufferLockBaseAddress(buffer, [])
		CGContext(data: CVPixelBufferGetBaseAddress(buffer), width: width, height: height, bitsPerComponent: 8,
			bytesPerRow: CVPixelBufferGetBytesPerRow(buffer), space: CGColorSpace(name: CGColorSpace.sRGB)!,
			bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)!
			.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
		CVPixelBufferUnlockBaseAddress(buffer, [])
		frames.append(buffer, withPresentationTime: CMTime(value: Int64(number), timescale: rate))
	}
}
input.markAsFinished()
let done = DispatchSemaphore(value: 0)
writer.finishWriting { done.signal() }
done.wait()
guard writer.status == .completed else {
	print("!! \(writer.error?.localizedDescription ?? "the video failed")")
	exit(1)
}
print("\(out.path): \(pictures.count) pictures, \(width)x\(height)")
