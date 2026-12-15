// Shrinks a demo tour video for phones on 4G and saves its first frame as the cover picture (macOS only).
//   swift shrink_video.swift <source video> <out.mp4> <out.jpg>
// 540 px wide at about 1.2 Mbps: sharp on a phone and about 3 MB for 20 seconds, where a stock 540p export runs at
// 7 Mbps and 20 MB, which shows a black screen for seconds on 4G. The index goes at the front of the file, so
// playback starts before the whole video has downloaded. No sound: tours play muted, like reels in a feed.
import AVFoundation
import AppKit

let arguments = CommandLine.arguments
guard arguments.count == 4 else { fatalError("usage: swift shrink_video.swift <source> <out.mp4> <out.jpg>") }
let source = AVURLAsset(url: URL(fileURLWithPath: arguments[1]))
let output = URL(fileURLWithPath: arguments[2])
try? FileManager.default.removeItem(at: output)

let track = source.tracks(withMediaType: .video)[0]
let shown = track.naturalSize.applying(track.preferredTransform)
let scale = min(1, 540 / abs(shown.width))
// Even sizes: H.264 needs them.
let width = Int(abs(shown.width) * scale) / 2 * 2
let height = Int(abs(shown.height) * scale) / 2 * 2

let reader = try AVAssetReader(asset: source)
let readerOutput = AVAssetReaderVideoCompositionOutput(
  videoTracks: [track], videoSettings: [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA])
// The composition applies the clip's rotation and scales it to the target size.
let composition = AVMutableVideoComposition(propertiesOf: source)
composition.renderSize = CGSize(width: width, height: height)
let instruction = AVMutableVideoCompositionInstruction()
instruction.timeRange = CMTimeRange(start: .zero, duration: source.duration)
let layer = AVMutableVideoCompositionLayerInstruction(assetTrack: track)
layer.setTransform(track.preferredTransform.concatenating(CGAffineTransform(scaleX: scale, y: scale)), at: .zero)
instruction.layerInstructions = [layer]
composition.instructions = [instruction]
readerOutput.videoComposition = composition
reader.add(readerOutput)

let writer = try AVAssetWriter(outputURL: output, fileType: .mp4)
writer.shouldOptimizeForNetworkUse = true
let writerInput = AVAssetWriterInput(mediaType: .video, outputSettings: [
  AVVideoCodecKey: AVVideoCodecType.h264,
  AVVideoWidthKey: width,
  AVVideoHeightKey: height,
  AVVideoCompressionPropertiesKey: [
    AVVideoAverageBitRateKey: 1_200_000,
    AVVideoProfileLevelKey: AVVideoProfileLevelH264MainAutoLevel,
    AVVideoMaxKeyFrameIntervalKey: 60,
  ],
])
writer.add(writerInput)

reader.startReading()
writer.startWriting()
writer.startSession(atSourceTime: .zero)
let done = DispatchSemaphore(value: 0)
writerInput.requestMediaDataWhenReady(on: DispatchQueue(label: "shrink")) {
  while writerInput.isReadyForMoreMediaData {
    guard let sample = readerOutput.copyNextSampleBuffer() else {
      writerInput.markAsFinished()
      writer.finishWriting { done.signal() }
      return
    }
    writerInput.append(sample)
  }
}
done.wait()
guard writer.status == .completed else { fatalError("could not shrink: \(String(describing: writer.error))") }

let generator = AVAssetImageGenerator(asset: AVURLAsset(url: output))
generator.appliesPreferredTrackTransform = true
let frame = try generator.copyCGImage(at: .zero, actualTime: nil)
let jpeg = NSBitmapImageRep(cgImage: frame).representation(using: .jpeg, properties: [.compressionFactor: 0.7])!
try jpeg.write(to: URL(fileURLWithPath: arguments[3]))
// Width, height and length in milliseconds: the length goes on the tour row, so the ranking can tell how much was watched.
print(width, height, Int(source.duration.seconds * 1000))
