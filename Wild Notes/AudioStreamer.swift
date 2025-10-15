//
//  AudioStreamer.swift
//  Wild Notes
//
//  Created by Srikar Madipalli on 9/12/25.
//

import AVFoundation
import Accelerate

final class AudioStreamer {
  private let engine = AVAudioEngine()
  private let session = AVAudioSession.sharedInstance()

  // Output format we need for the Realtime API
  private let outFormat = AVAudioFormat(commonFormat: .pcmFormatInt16,
                                        sampleRate: 24_000,
                                        channels: 1,
                                        interleaved: true)!

  private var converter: AVAudioConverter?

  /// Meter (0..1)
  var onLevel: ((Float) -> Void)?

  /// Base64-encoded PCM16@16k chunks (~100ms each)
  var onPCMBase64: ((String) -> Void)?

  func start() throws {
    do {
      try session.setCategory(.playAndRecord, mode: .spokenAudio,
                              options: [.allowBluetoothHFP, .duckOthers])
      try session.setPreferredSampleRate(48_000) // device native SR
      try session.setActive(true)
    } catch {
      print("Audio session setup failed: \(error)")
      throw error
    }

    let input = engine.inputNode
    let inFormat = input.inputFormat(forBus: 0)
    converter = AVAudioConverter(from: inFormat, to: outFormat)

    input.installTap(onBus: 0, bufferSize: 2048, format: inFormat) { [weak self] buffer, _ in
      guard let self = self, let converter = self.converter else { return }

      // ---- meter (same as before)
      if let ch = buffer.floatChannelData?.pointee {
        let frames = Int(buffer.frameLength)
        var meanSquare: Float = 0
        vDSP_measqv(ch, 1, &meanSquare, vDSP_Length(frames))
        var rms = sqrtf(meanSquare)
        rms = max(rms, 1e-6)
        var db = 20 * log10f(rms)
        if !db.isFinite { db = -80 }
        let level = min(max((db + 80) / 80, 0), 1)
        DispatchQueue.main.async { self.onLevel?(level) }
      }

      // ---- resample to 16k mono PCM16
      let ratio = self.outFormat.sampleRate / inFormat.sampleRate
      let outFrames = AVAudioFrameCount(Double(buffer.frameLength) * ratio + 1)
      guard let outBuffer = AVAudioPCMBuffer(pcmFormat: self.outFormat, frameCapacity: outFrames) else { return }

      var err: NSError?
      let status = converter.convert(to: outBuffer, error: &err) { _, ioStatus in
        ioStatus.pointee = .haveData
        return buffer
      }
      guard status == .haveData else { return }

      // send ~100ms chunks (2400 frames at 24k)
      let framesToSend = min(Int(outBuffer.frameLength), 2400)
      guard let ptr = outBuffer.int16ChannelData?.pointee else { return }
      let bytes = framesToSend * MemoryLayout<Int16>.size
      let data = Data(bytes: ptr, count: bytes)
      let b64 = data.base64EncodedString()
      self.onPCMBase64?(b64)
    }

    engine.prepare()
    do {
      try engine.start()
    } catch {
      print("Audio engine start failed: \(error)")
      throw error
    }
  }

  func stop() {
    engine.inputNode.removeTap(onBus: 0)
    engine.stop()
    try? session.setActive(false)
  }
}
