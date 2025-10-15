//
//  APIKeyConfigurationView.swift
//  Wild Notes
//
//  Created by Srikar Madipalli on 9/12/25.
//

import SwiftUI

struct APIKeyConfigurationView: View {
    @Binding var apiKey: String
    @Binding var isPresented: Bool
    @ObservedObject var configManager: ConfigManager
    
    @State private var showingInstructions = false
    @State private var showingFileCreation = false
    
    var body: some View {
        NavigationView {
            VStack(alignment: .leading, spacing: 20) {
                // Header
                VStack(alignment: .leading, spacing: 8) {
                    Text("OpenAI API Configuration")
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    Text("Configure your OpenAI API key to enable real-time transcription and AI-powered meeting assistance.")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                // API Key Input
                VStack(alignment: .leading, spacing: 8) {
                    Text("API Key")
                        .font(.headline)
                    
                    SecureField("Enter your OpenAI API key", text: $apiKey)
                        .textFieldStyle(.roundedBorder)
                        .autocapitalization(.none)
                        .disableAutocorrection(true)
                    
                    Text("Your API key is stored securely on your device and never shared.")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                // Configuration Options
                VStack(alignment: .leading, spacing: 12) {
                    Text("Configuration Options")
                        .font(.headline)
                    
                    Button(action: { showingInstructions = true }) {
                        HStack {
                            Image(systemName: "info.circle")
                            Text("How to get your API key")
                            Spacer()
                            Image(systemName: "chevron.right")
                        }
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(8)
                    }
                    .foregroundColor(.primary)
                    
                    Button(action: { showingFileCreation = true }) {
                        HStack {
                            Image(systemName: "doc.text")
                            Text("Create config file for easier setup")
                            Spacer()
                            Image(systemName: "chevron.right")
                        }
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(8)
                    }
                    .foregroundColor(.primary)
                }
                
                Spacer()
                
                // Action Buttons
                HStack(spacing: 12) {
                    Button("Cancel") {
                        isPresented = false
                    }
                    .buttonStyle(.bordered)
                    
                    Button("Save") {
                        if !apiKey.isEmpty && apiKey != "your-api-key-here" {
                            configManager.saveAPIKey(apiKey)
                            isPresented = false
                        }
                    }
                    .buttonStyle(.borderedProminent)
                    .disabled(apiKey.isEmpty || apiKey == "your-api-key-here")
                }
            }
            .padding()
            .navigationTitle("API Configuration")
            .navigationBarTitleDisplayMode(.inline)
            .navigationBarHidden(true)
        }
        .sheet(isPresented: $showingInstructions) {
            APIKeyInstructionsView()
        }
        .sheet(isPresented: $showingFileCreation) {
            ConfigFileCreationView(configManager: configManager)
        }
    }
}

struct APIKeyInstructionsView: View {
    @Environment(\.dismiss) private var dismiss
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text("How to get your OpenAI API key")
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    VStack(alignment: .leading, spacing: 12) {
                        InstructionStep(
                            number: 1,
                            title: "Visit OpenAI Platform",
                            description: "Go to https://platform.openai.com/api-keys"
                        )
                        
                        InstructionStep(
                            number: 2,
                            title: "Sign in or Create Account",
                            description: "Log in with your OpenAI account or create a new one"
                        )
                        
                        InstructionStep(
                            number: 3,
                            title: "Create API Key",
                            description: "Click 'Create new secret key' and give it a name"
                        )
                        
                        InstructionStep(
                            number: 4,
                            title: "Copy the Key",
                            description: "Copy the generated API key (it starts with 'sk-')"
                        )
                        
                        InstructionStep(
                            number: 5,
                            title: "Paste in App",
                            description: "Paste the API key in the field above and save"
                        )
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Important Notes:")
                            .font(.headline)
                        
                        Text("• Keep your API key secure and never share it")
                        Text("• You may need to add payment method to your OpenAI account")
                        Text("• API usage is charged based on your usage")
                        Text("• The app only uses the key for real-time transcription")
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(8)
                }
                .padding()
            }
            .navigationTitle("Instructions")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

struct ConfigFileCreationView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var configManager: ConfigManager
    @State private var showingSuccess = false
    @State private var showingError = false
    @State private var errorMessage = ""
    
    var body: some View {
        NavigationView {
            VStack(alignment: .leading, spacing: 20) {
                Text("Create Config File")
                    .font(.title2)
                    .fontWeight(.bold)
                
                Text("This will create a config.env file in your app's documents folder that you can edit directly.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                VStack(alignment: .leading, spacing: 12) {
                    Text("Benefits:")
                        .font(.headline)
                    
                    Text("• Edit API key in any text editor")
                    Text("• Easier to manage multiple configurations")
                    Text("• Can be shared between devices")
                    Text("• More secure than storing in app")
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(8)
                
                Spacer()
                
                Button("Create Config File") {
                    if configManager.createConfigFile() {
                        showingSuccess = true
                    } else {
                        errorMessage = "Failed to create config file. Please try again."
                        showingError = true
                    }
                }
                .buttonStyle(.borderedProminent)
                .frame(maxWidth: .infinity)
            }
            .padding()
            .navigationTitle("Config File")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
            .alert("Success", isPresented: $showingSuccess) {
                Button("OK") { dismiss() }
            } message: {
                Text("Config file created successfully! You can now edit config.env in your app's documents folder.")
            }
            .alert("Error", isPresented: $showingError) {
                Button("OK") { }
            } message: {
                Text(errorMessage)
            }
        }
    }
}

struct InstructionStep: View {
    let number: Int
    let title: String
    let description: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.headline)
                .foregroundColor(.white)
                .frame(width: 24, height: 24)
                .background(Color.accentColor)
                .clipShape(Circle())
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                
                Text(description)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
    }
}

#Preview {
    APIKeyConfigurationView(
        apiKey: .constant(""),
        isPresented: .constant(true),
        configManager: ConfigManager.shared
    )
}
