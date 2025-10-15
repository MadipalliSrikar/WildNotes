//
//  RealTimeClient.swift
//  Wild Notes
//
//  Created by Srikar Madipalli on 9/12/25.
//

import Foundation
import Combine

final class RealtimeClient: NSObject, ObservableObject {
  @Published var isConnected = false
  @Published var transcript: [String] = []
  @Published var answerStream = ""
  @Published var connectionError: String?

  private var ws: URLSessionWebSocketTask?
  private let urlSession: URLSession
  private let joiner = StreamJoiner()

    private let audio = AudioStreamer()
     private var onLevel: ((Float)->Void)?

     func setOnLevel(_ cb: @escaping (Float)->Void) {
       onLevel = cb
       audio.onLevel = cb
     }
  private var awaitingResponse = false
  private var apiKey: String = ""
  private var isWebSocketOpen = false
  private var currentUserTranscript = ""
  private var currentAssistantAudio = ""
  private var currentTranscriptSentence = ""
  private var isNewResponse = true
  private var lastDeltaTime = Date()
  private var delimiterTimer: Timer?
  private var reconnectTimer: Timer?
  private var reconnectAttempts = 0
  private let maxReconnectAttempts = 3
  
  override init() {
    let config = URLSessionConfiguration.default
    config.timeoutIntervalForRequest = 30
    config.timeoutIntervalForResource = 300 // Increased to 5 minutes for long conversations
    config.waitsForConnectivity = true
    config.allowsCellularAccess = true
    self.urlSession = URLSession(configuration: config)
    super.init()
  }

  // call this to start
  func connect(apiKey: String) {
    self.apiKey = apiKey
    connectionError = nil
    
    print("🔌 Connecting to OpenAI Realtime API...")

    // WebSocket endpoint - using the latest model name
    guard let url = URL(string: "wss://api.openai.com/v1/realtime?model=gpt-4o-realtime-preview-2024-12-17") else {
      connectionError = "Invalid WebSocket URL"
      print("❌ Invalid WebSocket URL")
      return
    }
    
    var req = URLRequest(url: url)
    req.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
    req.setValue("realtime=v1", forHTTPHeaderField: "OpenAI-Beta")
    
    let ws = urlSession.webSocketTask(with: req)
    ws.delegate = self
    self.ws = ws
    
    print("🌐 WebSocket task created, starting connection...")
    ws.resume()
  }

  func requestResponse() {
    guard isConnected else { return }
    
    // With server VAD, we don't need to manually commit audio before requesting response
    // The server already has the audio data and will process it automatically
    sendJSON(["type": "response.create", "response": ["modalities": ["text"]]])
    awaitingResponse = true
    print("📤 Requesting AI response (server VAD handles audio processing)")
  }
  
  func disconnect() {
    print("🔌 Disconnecting from WebSocket...")
    
    // Stop audio first
    audio.stop()
    
    // Cancel any pending reconnection attempts
    reconnectTimer?.invalidate()
    reconnectTimer = nil
    reconnectAttempts = 0
    
    // Mark WebSocket as closed to prevent further operations
    isWebSocketOpen = false
    
    // Give a small delay to let any pending audio be processed
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
      // Close the WebSocket gracefully
      self.ws?.cancel(with: .normalClosure, reason: "User disconnected".data(using: .utf8))
      self.ws = nil
      DispatchQueue.main.async {
        self.isConnected = false
      }
    }
  }
  
  private func attemptReconnection() {
    guard reconnectAttempts < maxReconnectAttempts else {
      print("❌ Max reconnection attempts reached")
      DispatchQueue.main.async {
        self.connectionError = "Connection lost. Please restart the meeting."
        self.isConnected = false
      }
      return
    }
    
    reconnectAttempts += 1
    print("🔄 Attempting reconnection \(reconnectAttempts)/\(maxReconnectAttempts)...")
    
    // Wait a bit before reconnecting
    reconnectTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: false) { [weak self] _ in
      self?.connect(apiKey: self?.apiKey ?? "")
    }
  }

  // MARK: - WS helpers

  private func sendJSON(_ obj: [String: Any]) {
    guard isWebSocketOpen, let ws = ws, ws.state == .running else {
      print("⚠️ WebSocket not open, skipping send")
      return
    }
    
    guard let data = try? JSONSerialization.data(withJSONObject: obj),
          let s = String(data: data, encoding: .utf8) else { 
      print("❌ Failed to serialize JSON")
      return 
    }
    
    if let type = obj["type"] as? String {
      print("📤 Sending: \(type)")
    }
    
    ws.send(.string(s)) { error in
      if let error = error {
        print("❌ Failed to send message: \(error)")
      } else {
        print("✅ Message sent successfully")
      }
    }
  }

  private func receiveLoop() {
    guard isWebSocketOpen, let ws = ws, ws.state == .running else {
      print("⚠️ WebSocket not open, stopping receive loop")
      return
    }
    
    ws.receive { [weak self] result in
      guard let self = self else { return }
      guard self.isWebSocketOpen else {
        print("⚠️ WebSocket closed during receive, stopping loop")
        return
      }
      
      switch result {
      case .success(let msg):
        switch msg {
        case .string(let s): 
          print("📨 Received message: \(String(s.prefix(100)))...")
          self.handleEventData(Data(s.utf8))
        case .data(let d):   
          print("📨 Received data: \(d.count) bytes")
          self.handleEventData(d)
        @unknown default: 
          print("📨 Received unknown message type")
          break
        }
      case .failure(let error):
        // Check if this is a "Socket is not connected" error during shutdown
        if let nsError = error as NSError?, nsError.domain == "NSPOSIXErrorDomain", nsError.code == 57 {
          print("⚠️ WebSocket receive error (socket not connected) - likely during shutdown")
          if !self.isWebSocketOpen {
            print("✅ Expected error during shutdown, ignoring")
            return
          }
        }
        
        print("❌ WebSocket receive error: \(error)")
        isWebSocketOpen = false
        
        // Check if this is a timeout error and we should attempt reconnection
        if let nsError = error as NSError?, nsError.code == -1001 {
          print("⏰ WebSocket timeout - attempting reconnection...")
          DispatchQueue.main.async {
            self.isConnected = false
            self.connectionError = "Connection timed out. Attempting to reconnect..."
          }
          attemptReconnection()
        } else {
          DispatchQueue.main.async {
            self.isConnected = false
            self.connectionError = "WebSocket connection failed: \(error.localizedDescription)"
          }
        }
        return
      }
      if self.isConnected { self.receiveLoop() }
    }
  }

  private func appendDelta(_ raw: String, to existing: inout String) {
    let delta = raw.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !delta.isEmpty else { return }

    let noSpaceBefore: Set<Character> = [".", ",", "!", "?", ":", ";", "%"]

    let needsSpace: Bool = {
        guard let last = existing.last, !last.isWhitespace else { return false }
        guard let first = delta.first else { return false }
        return !noSpaceBefore.contains(first)
    }()

    if needsSpace { existing.append(" ") }
    existing.append(delta)
}

  // Ensures the stream ends with exactly `n` newlines (use n=2 for a blank line)
  private func ensureTrailingNewlines(_ n: Int, for s: inout String) {
    // Count how many trailing \n there are now
    var count = 0
    for c in s.reversed() {
        if c == "\n" { count += 1 } else { break }
    }
    if count < n {
        s.append(String(repeating: "\n", count: n - count))
    } else if count > n {
        // Trim extras so it's stable
        s.removeLast(count - n)
    }
}

  private func handleEventData(_ data: Data) {
    guard let obj = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
          let type = obj["type"] as? String else { 
      print("❌ Failed to parse message data")
      return 
    }

    print("📋 Processing event type: \(type)")
    
    // Debug: Print all event types we receive
    if type.contains("response") {
        print("🔍 Response event: \(type)")
    }

      // streaming text deltas (names can vary; handle both forms)
      if type == "response.delta" || type == "response.text.delta" || type == "response.output_text.delta" || type == "response.audio_transcript.delta" || type == "response.content_part.delta" {
          if let delta = obj["delta"] as? String {
              print("📝 Text delta: \(delta)")
              DispatchQueue.main.async {
                  self.isNewResponse = false
                  self.appendDelta(delta, to: &self.answerStream)
                  
                  // Update last delta time and set timer for delimiter
                  self.lastDeltaTime = Date()
                  self.delimiterTimer?.invalidate()
                  self.delimiterTimer = Timer.scheduledTimer(withTimeInterval: 2.0, repeats: false) { _ in
                      // Add delimiter if no new deltas for 2 seconds
                      if !self.answerStream.isEmpty && !self.answerStream.hasSuffix("\n\n---\n\n") {
                          self.answerStream.append("\n\n---\n\n")
                          print("🔗 Added delimiter via timer. Current answerStream length: \(self.answerStream.count)")
                      }
                  }
              }
          }
          return
      }

      if type == "response.completed" || type == "response.text.done" || type == "response.output_text.done" || type == "response.audio_transcript.done" || type == "response.output_item.done" || type == "response.done" || type == "response.content_part.done" {
          print("✅ Response text completed - type: \(type)")
          DispatchQueue.main.async {
              // Mark that the next response will be new
              self.isNewResponse = true
              self.awaitingResponse = false
              // Add delimiter when response finishes
              self.answerStream.append("\n\n---\n\n")
              print("🔗 Added delimiter. Current answerStream length: \(self.answerStream.count)")
          }
          return
      }

    // when server VAD commits a user item with transcription
    if type == "conversation.item.created",
       let item = obj["item"] as? [String: Any],
       let content = item["content"] as? [[String: Any]] {

      if let stt = content.first(where: { ($0["type"] as? String) == "input_audio_transcription" }),
         let text = (stt["transcript"] as? String) ?? (stt["text"] as? String) {
        print("🎤 Transcription: \(text)")
        DispatchQueue.main.async { 
          // Add complete sentence to transcript
          self.transcript.append(text)
          self.currentTranscriptSentence = ""
        }
        
        // Request a response after getting transcription
        if !self.awaitingResponse {
          DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            self.requestResponse()
          }
        }
      }
      if let textPart = content.first(where: { ($0["type"] as? String) == "input_text" }),
         let text = textPart["text"] as? String {
        print("📝 Input text: \(text)")
        DispatchQueue.main.async { self.transcript.append(text) }
      }
    }
    
    // Handle session updates
    if type == "session.updated" {
      print("✅ Session updated successfully")
      return
    }
    
    // Handle input_audio_buffer.committed (not needed with server VAD)
    if type == "input_audio_buffer.committed" {
      print("✅ Audio buffer committed by server VAD")
      return
    }
    
    // Handle errors from OpenAI
    if type == "error" {
      if let error = obj["error"] as? [String: Any],
         let message = error["message"] as? String {
        print("❌ OpenAI Error: \(message)")
        
        // Log buffer-related errors (server VAD handles buffer management)
        if message.contains("buffer too small") || message.contains("audio buffer") {
          print("🔄 Buffer error - server VAD should handle this automatically")
        }
        
        DispatchQueue.main.async {
          self.connectionError = "OpenAI API Error: \(message)"
        }
      }
      return
    }
    
    // Handle response.created
    if type == "response.created" {
      print("✅ Response created, waiting for deltas...")
      return
    }
    
    // Handle transcription deltas
    if type == "conversation.item.input_audio_transcription.delta" {
      if let delta = obj["delta"] as? String {
        print("📝 Transcription delta: \(delta)")
        currentUserTranscript += delta
        currentTranscriptSentence += delta
        
        // Check if we have a complete sentence (ends with punctuation)
        let trimmedDelta = delta.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmedDelta.isEmpty && (trimmedDelta.last == "." || trimmedDelta.last == "!" || trimmedDelta.last == "?" || trimmedDelta.last == ",") {
          DispatchQueue.main.async { 
            self.transcript.append(self.currentTranscriptSentence.trimmingCharacters(in: .whitespacesAndNewlines))
            self.currentTranscriptSentence = ""
          }
        }
      }
      return
    }
    
    // Handle transcription completion
    if type == "conversation.item.input_audio_transcription.completed" {
      if let transcript = obj["transcript"] as? String {
        print("✅ Transcription completed: \(transcript)")
        DispatchQueue.main.async { 
          // Add any remaining sentence fragment
          if !self.currentTranscriptSentence.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            self.transcript.append(self.currentTranscriptSentence.trimmingCharacters(in: .whitespacesAndNewlines))
          }
          self.currentUserTranscript = ""
          self.currentTranscriptSentence = ""
        }
      }
      return
    }
    
    // Handle audio response deltas
    if type == "response.audio.delta" {
      if let delta = obj["delta"] as? String {
        print("🔊 Audio delta received")
        currentAssistantAudio += delta
        // TODO: Play audio delta
      }
      return
    }
    
    // Handle audio transcript deltas (now handled above with other text deltas)
    
    // Handle audio completion
    if type == "response.audio.done" {
      print("✅ Audio response completed")
      currentAssistantAudio = ""
      return
    }
    
    // Handle rate limits updates
    if type == "rate_limits.updated" {
      print("📊 Rate limits updated")
      if let rateLimits = obj["rate_limits"] as? [[String: Any]] {
        for limit in rateLimits {
          if let name = limit["name"] as? String,
             let remaining = limit["remaining"] as? Int {
            print("📊 Rate limit \(name): \(remaining) remaining")
          }
        }
      }
      return
    }
    
    // Handle any other event types
    if type != "session.updated" && type != "conversation.item.created" && 
       !type.contains("response") && !type.contains("delta") && !type.contains("done") &&
       type != "input_audio_buffer.committed" && type != "error" && type != "response.created" &&
       type != "conversation.item.input_audio_transcription.delta" &&
       type != "conversation.item.input_audio_transcription.completed" &&
       type != "response.audio.delta" && type != "response.audio_transcript.delta" &&
       type != "response.audio.done" && type != "rate_limits.updated" &&
       type != "response.content_part.delta" && type != "response.content_part.done" &&
       type != "response.output_item.done" {
      print("🔍 Unhandled event type: \(type)")
    }
  }
}

// MARK: - URLSessionWebSocketDelegate
extension RealtimeClient: URLSessionWebSocketDelegate {
  func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask, didOpenWithProtocol protocol: String?) {
    print("✅ WebSocket connection established")
    isWebSocketOpen = true
    reconnectAttempts = 0 // Reset reconnection attempts on successful connection
    
    DispatchQueue.main.async {
      self.isConnected = true
      self.connectionError = nil // Clear any previous errors
    }
    
    // Start the receive loop
    receiveLoop()
    
    // Configure session
    sendJSON([
      "type": "session.update",
      "session": [
        "turn_detection": ["type": "server_vad", "silence_duration_ms": 600],
        "input_audio_format": "pcm16",
        "input_audio_transcription": ["model": "gpt-4o-mini-transcribe"],
        "instructions": "You are a meeting copilot. Be concise. Extract actions with owner and due when explicit."
      ]
    ])
    print("📝 Session configuration sent")
    
    // Start audio streaming
    audio.onPCMBase64 = { [weak self] b64 in
      guard let self = self else { return }
      self.sendJSON(["type": "input_audio_buffer.append", "audio": b64])
      print("📤 Audio data streamed to server")
    }
    
    // With server VAD, we don't need to manually commit audio buffers
    // The server automatically detects speech boundaries and processes audio
    print("🎯 Using server VAD - no manual audio buffer commits needed")
    
    // Start audio
    do {
      try audio.start()
      print("🎤 Audio streaming started")
    } catch {
      print("❌ Failed to start audio: \(error)")
      DispatchQueue.main.async {
        self.connectionError = "Failed to start audio: \(error.localizedDescription)"
      }
    }
  }
  
  func urlSession(_ session: URLSession, webSocketTask: URLSessionWebSocketTask, didCloseWith closeCode: URLSessionWebSocketTask.CloseCode, reason: Data?) {
    print("🔌 WebSocket connection closed with code: \(closeCode)")
    isWebSocketOpen = false
    
    if let reason = reason, let reasonString = String(data: reason, encoding: .utf8) {
      print("🔌 Close reason: \(reasonString)")
    }
    
    // Handle different close codes
    switch closeCode {
    case .normalClosure:
      print("✅ WebSocket closed normally")
      DispatchQueue.main.async {
        self.isConnected = false
      }
    case .goingAway:
      print("⚠️ WebSocket closed - server going away (code 1001)")
      // Attempt reconnection for server going away
      attemptReconnection()
    case .protocolError:
      print("❌ WebSocket protocol error")
      DispatchQueue.main.async {
        self.isConnected = false
        self.connectionError = "WebSocket protocol error"
      }
    case .unsupportedData:
      print("❌ WebSocket unsupported data")
      DispatchQueue.main.async {
        self.isConnected = false
        self.connectionError = "WebSocket unsupported data"
      }
    default:
      print("⚠️ WebSocket closed with unexpected code: \(closeCode.rawValue)")
      // Attempt reconnection for unexpected closures
      attemptReconnection()
    }
  }
  
  func urlSession(_ session: URLSession, task: URLSessionTask, didCompleteWithError error: Error?) {
    if let error = error {
      print("❌ WebSocket task completed with error: \(error)")
      
      // Check if this is a timeout error and we should attempt reconnection
      if let nsError = error as NSError?, nsError.code == -1001 {
        print("⏰ WebSocket task timeout - attempting reconnection...")
        attemptReconnection()
      } else {
        DispatchQueue.main.async {
          self.isConnected = false
          self.connectionError = "WebSocket connection failed: \(error.localizedDescription)"
        }
      }
    }
  }
}
