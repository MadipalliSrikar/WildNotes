//
//  ContentView.swift
//  Wild Notes
//
//  Created by Srikar Madipalli on 9/12/25.
//

import SwiftUI
import Foundation

// Enhanced code block detection and formatting
func hasCodeBlocks(_ text: String) -> Bool {
  let hasBlocks = text.contains("```")
  print("🔍 hasCodeBlocks - Text: \(text.prefix(100))...")
  print("🔍 hasCodeBlocks - Contains ```: \(hasBlocks)")
  return hasBlocks
}

func extractCodeBlocks(_ text: String) -> [(String, String)] {
  var codeBlocks: [(String, String)] = []
  let components = text.components(separatedBy: "```")
  
  print("🔍 extractCodeBlocks - Text: \(text.prefix(200))...")
  print("🔍 extractCodeBlocks - Components count: \(components.count)")
  
  // Simple approach: process every other component as language/code pairs
  for i in stride(from: 1, to: components.count, by: 2) {
    if i + 1 < components.count {
      let language = components[i].trimmingCharacters(in: .whitespacesAndNewlines)
      let code = components[i + 1].trimmingCharacters(in: .whitespacesAndNewlines)
      print("🔍 extractCodeBlocks - Language: '\(language)', Code: '\(code.prefix(50))...'")
      if !code.isEmpty {
        codeBlocks.append((language, code))
      }
    }
  }
  
  print("🔍 extractCodeBlocks - Found \(codeBlocks.count) code blocks")
  return codeBlocks
}

func formatCodeBlock(_ text: String) -> String {
  let codeBlocks = extractCodeBlocks(text)
  var formattedText = text
  
  for (language, code) in codeBlocks {
    let originalBlock = "```\(language)\n\(code)\n```"
    let formattedBlock = "```\(language)\n\(code)\n```"
    formattedText = formattedText.replacingOccurrences(of: originalBlock, with: formattedBlock)
  }
  
  return formattedText
}

// MARK: - Syntax Highlighter
struct SyntaxHighlighter {
  static func highlight(_ code: String, language: String) -> AttributedString {
    var attributedString = AttributedString(code)
    
    // Set base attributes
    attributedString.font = .system(.body, design: .monospaced)
    attributedString.foregroundColor = .primary
    
    // Apply basic syntax highlighting based on language
    switch language.lowercased() {
    case "javascript", "js":
      highlightJavaScript(&attributedString)
    case "swift":
      highlightSwift(&attributedString)
    case "python", "py":
      highlightPython(&attributedString)
    case "html":
      highlightHTML(&attributedString)
    case "css":
      highlightCSS(&attributedString)
    case "json":
      highlightJSON(&attributedString)
    default:
      // Basic highlighting for unknown languages
      highlightGeneric(&attributedString)
    }
    
    return attributedString
  }
  
  private static func highlightJavaScript(_ attributedString: inout AttributedString) {
    let keywords = ["function", "const", "let", "var", "if", "else", "for", "while", "return", "class", "import", "export", "from", "async", "await", "try", "catch", "finally", "throw", "new", "this", "true", "false", "null", "undefined"]
    applyKeywordHighlighting(&attributedString, keywords: keywords)
    applyStringHighlighting(&attributedString)
    applyCommentHighlighting(&attributedString, pattern: #"//.*$"#)
  }
  
  private static func highlightSwift(_ attributedString: inout AttributedString) {
    let keywords = ["func", "let", "var", "if", "else", "for", "while", "return", "class", "struct", "enum", "protocol", "import", "public", "private", "internal", "static", "mutating", "override", "super", "self", "true", "false", "nil", "guard", "defer", "do", "catch", "try", "throws", "rethrows"]
    applyKeywordHighlighting(&attributedString, keywords: keywords)
    applyStringHighlighting(&attributedString)
    applyCommentHighlighting(&attributedString, pattern: #"//.*$"#)
  }
  
  private static func highlightPython(_ attributedString: inout AttributedString) {
    let keywords = ["def", "class", "if", "else", "elif", "for", "while", "return", "import", "from", "as", "try", "except", "finally", "with", "lambda", "and", "or", "not", "in", "is", "True", "False", "None", "pass", "break", "continue", "yield", "async", "await"]
    applyKeywordHighlighting(&attributedString, keywords: keywords)
    applyStringHighlighting(&attributedString)
    applyCommentHighlighting(&attributedString, pattern: #"#.*$"#)
  }
  
  private static func highlightHTML(_ attributedString: inout AttributedString) {
    applyHTMLTagHighlighting(&attributedString)
    applyCommentHighlighting(&attributedString, pattern: #"<!--.*-->"#)
  }
  
  private static func highlightCSS(_ attributedString: inout AttributedString) {
    applyCSSPropertyHighlighting(&attributedString)
    applyCommentHighlighting(&attributedString, pattern: #"/\*.*?\*/"#)
  }
  
  private static func highlightJSON(_ attributedString: inout AttributedString) {
    applyJSONKeyHighlighting(&attributedString)
    applyStringHighlighting(&attributedString)
  }
  
  private static func highlightGeneric(_ attributedString: inout AttributedString) {
    applyStringHighlighting(&attributedString)
    applyCommentHighlighting(&attributedString, pattern: #"//.*$|#.*$"#)
  }
  
  private static func applyKeywordHighlighting(_ attributedString: inout AttributedString, keywords: [String]) {
    for keyword in keywords {
      let pattern = "\\b\(keyword)\\b"
      if let regex = try? NSRegularExpression(pattern: pattern, options: []) {
        let nsString = String(attributedString.characters)
        let matches = regex.matches(in: nsString, range: NSRange(location: 0, length: nsString.count))
        for match in matches.reversed() {
          let range = Range(match.range, in: nsString)!
          let startIndex = attributedString.index(attributedString.startIndex, offsetByCharacters: range.lowerBound.utf16Offset(in: nsString))
          let endIndex = attributedString.index(startIndex, offsetByCharacters: nsString.distance(from: range.lowerBound, to: range.upperBound))
          attributedString[startIndex..<endIndex].foregroundColor = .blue
          attributedString[startIndex..<endIndex].font = .system(.body, design: .monospaced).weight(.semibold)
        }
      }
    }
  }
  
  private static func applyStringHighlighting(_ attributedString: inout AttributedString) {
    let pattern = #""[^"]*""|'[^']*'"#
    if let regex = try? NSRegularExpression(pattern: pattern, options: []) {
      let nsString = String(attributedString.characters)
      let matches = regex.matches(in: nsString, range: NSRange(location: 0, length: nsString.count))
      for match in matches.reversed() {
        let range = Range(match.range, in: nsString)!
        let startIndex = attributedString.index(attributedString.startIndex, offsetByCharacters: range.lowerBound.utf16Offset(in: nsString))
        let endIndex = attributedString.index(startIndex, offsetByCharacters: nsString.distance(from: range.lowerBound, to: range.upperBound))
        attributedString[startIndex..<endIndex].foregroundColor = .green
      }
    }
  }
  
  private static func applyCommentHighlighting(_ attributedString: inout AttributedString, pattern: String) {
    if let regex = try? NSRegularExpression(pattern: pattern, options: []) {
      let nsString = String(attributedString.characters)
      let matches = regex.matches(in: nsString, range: NSRange(location: 0, length: nsString.count))
      for match in matches.reversed() {
        let range = Range(match.range, in: nsString)!
        let startIndex = attributedString.index(attributedString.startIndex, offsetByCharacters: range.lowerBound.utf16Offset(in: nsString))
        let endIndex = attributedString.index(startIndex, offsetByCharacters: nsString.distance(from: range.lowerBound, to: range.upperBound))
        attributedString[startIndex..<endIndex].foregroundColor = .gray
      }
    }
  }
  
  private static func applyHTMLTagHighlighting(_ attributedString: inout AttributedString) {
    let pattern = #"<[^>]+>"#
    if let regex = try? NSRegularExpression(pattern: pattern, options: []) {
      let nsString = String(attributedString.characters)
      let matches = regex.matches(in: nsString, range: NSRange(location: 0, length: nsString.count))
      for match in matches.reversed() {
        let range = Range(match.range, in: nsString)!
        let startIndex = attributedString.index(attributedString.startIndex, offsetByCharacters: range.lowerBound.utf16Offset(in: nsString))
        let endIndex = attributedString.index(startIndex, offsetByCharacters: nsString.distance(from: range.lowerBound, to: range.upperBound))
        attributedString[startIndex..<endIndex].foregroundColor = .red
      }
    }
  }
  
  private static func applyCSSPropertyHighlighting(_ attributedString: inout AttributedString) {
    let pattern = #"\w+(?=\s*:)"#
    if let regex = try? NSRegularExpression(pattern: pattern, options: []) {
      let nsString = String(attributedString.characters)
      let matches = regex.matches(in: nsString, range: NSRange(location: 0, length: nsString.count))
      for match in matches.reversed() {
        let range = Range(match.range, in: nsString)!
        let startIndex = attributedString.index(attributedString.startIndex, offsetByCharacters: range.lowerBound.utf16Offset(in: nsString))
        let endIndex = attributedString.index(startIndex, offsetByCharacters: nsString.distance(from: range.lowerBound, to: range.upperBound))
        attributedString[startIndex..<endIndex].foregroundColor = .blue
      }
    }
  }
  
  private static func applyJSONKeyHighlighting(_ attributedString: inout AttributedString) {
    let pattern = #""[^"]*"(?=\s*:)"#
    if let regex = try? NSRegularExpression(pattern: pattern, options: []) {
      let nsString = String(attributedString.characters)
      let matches = regex.matches(in: nsString, range: NSRange(location: 0, length: nsString.count))
      for match in matches.reversed() {
        let range = Range(match.range, in: nsString)!
        let startIndex = attributedString.index(attributedString.startIndex, offsetByCharacters: range.lowerBound.utf16Offset(in: nsString))
        let endIndex = attributedString.index(startIndex, offsetByCharacters: nsString.distance(from: range.lowerBound, to: range.upperBound))
        attributedString[startIndex..<endIndex].foregroundColor = .blue
      }
    }
  }
}

struct ContentView: View {
  @StateObject private var rt = RealtimeClient()
  @StateObject private var configManager = ConfigManager.shared
  @State private var started = false
  @State private var level: Float = 0      // still shows the meter
  @State private var errorMessage: String = ""
  @State private var showError = false
  @State private var showAPIKeyInput = false
  @State private var tempAPIKey = ""
  @State private var transcriptScrollToBottom = false
  @State private var answerScrollToBottom = false

  var body: some View {
    VStack(alignment: .leading, spacing: 16) {
      HStack {
        Circle().fill(started ? (rt.isConnected ? .green : .orange) : .red).frame(width: 10, height: 10)
        Text(started ? (rt.isConnected ? "Recording" : "Connecting...") : "Stopped")
        Spacer()
        if started {
          Button("End meeting") { 
            rt.disconnect(); 
            stopMeter(); 
            started = false
          }
        } else {
          Button("Start") { startAll() }
            .buttonStyle(.borderedProminent)
        }
      }

      // API Key Status and Configuration
      VStack(alignment: .leading, spacing: 8) {
        HStack {
          Image(systemName: configManager.hasAPIKey() ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
            .foregroundColor(configManager.hasAPIKey() ? .green : .orange)
          Text(configManager.hasAPIKey() ? "API Key Configured" : "API Key Required")
            .font(.subheadline)
          Spacer()
          Button("Configure") {
            showAPIKeyInput = true
            tempAPIKey = configManager.apiKey
          }
          .buttonStyle(.bordered)
        }
        
        if !configManager.hasAPIKey() {
          Text("Please configure your OpenAI API key to use the app")
            .font(.caption)
            .foregroundColor(.secondary)
        }
      }
      .padding(.vertical, 4)

      // simple meter bar
      ZStack(alignment: .leading) {
        Capsule().fill(.gray.opacity(0.15)).frame(height: 12)
        Capsule().fill(.blue).frame(width: CGFloat(level) * 280, height: 12)
      }
      .frame(width: 280)

      Group {
        Text("Transcript").font(.headline)
        ScrollViewReader { proxy in
          ScrollView {
            VStack(alignment: .leading, spacing: 8) {
              ForEach(Array(rt.transcript.suffix(50).enumerated()), id: \.offset) { index, line in
                Text(line)
                  .foregroundStyle(.primary)
                  .padding(.vertical, 2)
                  .id("transcript-\(index)")
              }
            }
            .padding(.horizontal, 4)
          }
          .frame(maxHeight: 180)
          .onChange(of: rt.transcript.count) { _, _ in
            withAnimation(.easeInOut(duration: 0.3)) {
              proxy.scrollTo("transcript-\(rt.transcript.count - 1)", anchor: .bottom)
            }
          }
        }

        Text("Answer").font(.headline)
        ScrollViewReader { proxy in
          ScrollView {
            VStack(alignment: .leading, spacing: 20) {
              ForEach(rt.answerStream.components(separatedBy: "\n\n---\n\n").filter { !$0.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }, id: \.self) { response in
                let _ = print("📝 Rendering response component: '\(response.prefix(50))...' (length: \(response.count))")
                if !response.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                  CodeBlockView(text: response.trimmingCharacters(in: .whitespacesAndNewlines))
                }
              }
            }
            .padding(.horizontal, 4)
            .id("answer-content")
          }
          .frame(maxHeight: 300)
          .onChange(of: rt.answerStream) { _, _ in
            withAnimation(.easeInOut(duration: 0.3)) {
              proxy.scrollTo("answer-content", anchor: .bottom)
            }
          }
        }
      }

      Spacer()
    }
    .padding()
    .alert("Error", isPresented: $showError) {
      Button("OK") { showError = false }
    } message: {
      Text(errorMessage)
    }
    .onChange(of: rt.connectionError) { _, newError in
      if let error = newError {
        errorMessage = error
        showError = true
      }
    }
    .sheet(isPresented: $showAPIKeyInput) {
      APIKeyConfigurationView(
        apiKey: $tempAPIKey,
        isPresented: $showAPIKeyInput,
        configManager: configManager
      )
    }
  }

  private func startAll() {
    guard configManager.hasAPIKey() else { 
      errorMessage = "Please configure your OpenAI API key first"
      showError = true
      return 
    }
    
    // Clear the board before starting new meeting
    rt.transcript.removeAll()
    rt.answerStream = ""
    
      // start realtime stream (it will start audio itself)
      rt.connect(apiKey: configManager.apiKey)
         // hook its meter
        rt.setOnLevel { lvl in level = lvl }
         started = true
         errorMessage = ""
      }

  private func stopMeter() {
      // audio stops in rt.disconnect(); just clear the UI bar
      level = 0
  }
}

// MARK: - Code Block View
enum ContentPart {
  case text(String)
  case code(String, String) // language, code
}

struct CodeBlockView: View {
  let text: String
  @State private var showCopyButton = false
  
  var body: some View {
    VStack(alignment: .leading, spacing: 0) {
      if hasCodeBlocks(text) {
        // Render code blocks with proper formatting
        VStack(alignment: .leading, spacing: 12) {
          let codeBlocks = extractCodeBlocks(text)
          let nonCodeParts = splitTextByCodeBlocks(text)
          
          let _ = print("🔍 CodeBlockView - Found \(codeBlocks.count) code blocks, \(nonCodeParts.count) text parts")
          let _ = print("🔍 CodeBlockView - Text preview: \(text.prefix(100))...")
          
          // Render text parts and code blocks in order
          let allParts = interleaveTextAndCode(textParts: nonCodeParts, codeBlocks: codeBlocks)
          
          ForEach(Array(allParts.enumerated()), id: \.offset) { index, part in
            switch part {
            case .text(let content):
              if !content.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                Text(content)
                  .font(.body)
                  .textSelection(.enabled)
              }
            case .code(let language, let code):
              let _ = print("🔍 CodeBlockView - Rendering code block: language='\(language)', code='\(code.prefix(50))...'")
              VStack(alignment: .leading, spacing: 4) {
                HStack {
                  if !language.isEmpty {
                    Text(language.uppercased())
                      .font(.caption)
                      .fontWeight(.semibold)
                      .foregroundColor(.secondary)
                      .padding(.horizontal, 8)
                      .padding(.vertical, 2)
                      .background(Color.blue.opacity(0.1))
                      .cornerRadius(4)
                  }
                  Spacer()
                  Button(action: {
                    UIPasteboard.general.string = code
                  }) {
                    Image(systemName: "doc.on.doc")
                      .font(.caption)
                      .foregroundColor(.secondary)
                  }
                }
                
                ScrollView(.horizontal, showsIndicators: false) {
                  Text(SyntaxHighlighter.highlight(code, language: language))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding()
                    .background(Color.black.opacity(0.05))
                    .overlay(
                      RoundedRectangle(cornerRadius: 8)
                        .stroke(Color.gray.opacity(0.3), lineWidth: 1)
                    )
                    .cornerRadius(8)
                }
              }
            }
          }
        }
      } else {
        // Regular text
        let _ = print("🔍 CodeBlockView - No code blocks found, rendering as regular text")
        Text(text)
          .font(.body)
          .textSelection(.enabled)
      }
    }
    .padding(.vertical, 8)
    .padding(.horizontal, 12)
    .background(hasCodeBlocks(text) ? Color.clear : Color.gray.opacity(0.1))
    .overlay(
      RoundedRectangle(cornerRadius: 8)
        .stroke(hasCodeBlocks(text) ? Color.clear : Color.gray.opacity(0.3), lineWidth: 1)
    )
    .cornerRadius(8)
    .onHover { hovering in
      showCopyButton = hovering
    }
  }
  
  private func splitTextByCodeBlocks(_ text: String) -> [String] {
    let components = text.components(separatedBy: "```")
    var result: [String] = []
    
    for (index, component) in components.enumerated() {
      if index % 2 == 0 {
        // This is text outside code blocks
        let trimmed = component.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
          result.append(component)
        }
      }
    }
    
    return result
  }
  
  private func interleaveTextAndCode(textParts: [String], codeBlocks: [(String, String)]) -> [ContentPart] {
    var result: [ContentPart] = []
    let components = text.components(separatedBy: "```")
    
    for (index, component) in components.enumerated() {
      if index % 2 == 0 {
        // This is text outside code blocks
        let trimmed = component.trimmingCharacters(in: .whitespacesAndNewlines)
        if !trimmed.isEmpty {
          result.append(.text(component))
        }
      } else {
        // This is a code block
        let codeIndex = (index - 1) / 2
        if codeIndex < codeBlocks.count {
          let (language, code) = codeBlocks[codeIndex]
          if !code.isEmpty {
            result.append(.code(language, code))
          }
        }
      }
    }
    
    return result
  }
}

