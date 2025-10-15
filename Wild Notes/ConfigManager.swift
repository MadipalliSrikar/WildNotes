//
//  ConfigManager.swift
//  Wild Notes
//
//  Created by Srikar Madipalli on 9/12/25.
//

import Foundation

class ConfigManager: ObservableObject {
    static let shared = ConfigManager()
    
    @Published var apiKey: String = ""
    
    private let apiKeyKey = "OpenAI_API_Key"
    
  private init() {
    loadAPIKey()
    print("🔧 ConfigManager initialized. API Key loaded: \(!apiKey.isEmpty)")
  }
    
    func loadAPIKey() {
        print("🔍 Loading API key...")
        
        // First try to load from UserDefaults (for runtime storage)
        if let storedKey = UserDefaults.standard.string(forKey: apiKeyKey), !storedKey.isEmpty {
            print("✅ Found API key in UserDefaults")
            apiKey = storedKey
            return
        }
        
        // Try to load from environment variables
        if let envKey = ProcessInfo.processInfo.environment["OPENAI_API_KEY"], !envKey.isEmpty {
            print("✅ Found API key in environment variables")
            apiKey = envKey
            saveAPIKey(envKey)
            return
        }
        
        // Try to load from a local config file
        if let fileKey = loadFromConfigFile() {
            print("✅ Found API key in config file")
            apiKey = fileKey
            saveAPIKey(fileKey)
            return
        }
        
        // Try to load from a bundled config file
        if let bundledKey = loadFromBundledConfig() {
            print("✅ Found API key in bundled config")
            apiKey = bundledKey
            saveAPIKey(bundledKey)
            return
        }
        
        print("❌ No API key found in any source")
    }
    
    func saveAPIKey(_ key: String) {
        apiKey = key
        UserDefaults.standard.set(key, forKey: apiKeyKey)
    }
    
    private func loadFromConfigFile() -> String? {
        // First try the app's documents directory
        if let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first {
            let configURL = documentsPath.appendingPathComponent("config.env")
            
            if let content = try? String(contentsOf: configURL, encoding: .utf8) {
                if let apiKey = parseAPIKeyFromContent(content), !apiKey.isEmpty {
                    return apiKey
                }
            }
        }
        
        // For development, also try the project directory
        #if DEBUG
        let projectConfigURL = URL(fileURLWithPath: "/Users/srikarmadipalli/Documents/Micro Saas/My Cluely/Wild Notes/config.env")
        
        if let content = try? String(contentsOf: projectConfigURL, encoding: .utf8) {
            if let apiKey = parseAPIKeyFromContent(content), !apiKey.isEmpty {
                print("✅ Loaded API key from project directory")
                return apiKey
            }
        }
        #endif
        
        return nil
    }
    
    private func loadFromBundledConfig() -> String? {
        guard let bundleURL = Bundle.main.url(forResource: "config", withExtension: "env") else {
            return nil
        }
        
        guard let content = try? String(contentsOf: bundleURL, encoding: .utf8) else {
            return nil
        }
        
        return parseAPIKeyFromContent(content)
    }
    
    private func parseAPIKeyFromContent(_ content: String) -> String? {
        let lines = content.components(separatedBy: .newlines)
        
        for line in lines {
            let trimmedLine = line.trimmingCharacters(in: .whitespaces)
            
            // Skip empty lines and comments
            if trimmedLine.isEmpty || trimmedLine.hasPrefix("#") {
                continue
            }
            
            // Look for OPENAI_API_KEY=value pattern
            if trimmedLine.hasPrefix("OPENAI_API_KEY=") {
                let keyValue = String(trimmedLine.dropFirst("OPENAI_API_KEY=".count))
                let cleanedKey = keyValue.trimmingCharacters(in: .whitespacesAndNewlines)
                
                // Remove quotes if present
                if (cleanedKey.hasPrefix("\"") && cleanedKey.hasSuffix("\"")) ||
                   (cleanedKey.hasPrefix("'") && cleanedKey.hasSuffix("'")) {
                    return String(cleanedKey.dropFirst().dropLast())
                }
                
                return cleanedKey.isEmpty ? nil : cleanedKey
            }
        }
        
        return nil
    }
    
    func createConfigFile() -> Bool {
        guard let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first else {
            return false
        }
        
        let configURL = documentsPath.appendingPathComponent("config.env")
        
        let configContent = """
# OpenAI API Configuration
# Replace 'your-api-key-here' with your actual OpenAI API key
OPENAI_API_KEY=your-api-key-here

# Instructions:
# 1. Replace 'your-api-key-here' with your actual OpenAI API key
# 2. Make sure to keep this file secure and don't share it
# 3. Get your API key from: https://platform.openai.com/api-keys
"""
        
        do {
            try configContent.write(to: configURL, atomically: true, encoding: .utf8)
            return true
        } catch {
            print("Failed to create config file: \(error)")
            return false
        }
    }
    
    func hasAPIKey() -> Bool {
        return !apiKey.isEmpty && apiKey != "your-api-key-here"
    }
}
