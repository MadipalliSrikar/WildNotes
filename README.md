# Wild Notes

A real-time AI-powered meeting assistant for macOS that provides live transcription and intelligent responses during meetings and conversations.

## Features

- **Real-time Audio Transcription**: Live speech-to-text using OpenAI's Realtime API
- **AI-Powered Responses**: Intelligent meeting assistance with code syntax highlighting
- **Audio Level Monitoring**: Visual audio meter to track speaking levels
- **Secure API Key Management**: Safe storage and configuration of OpenAI API keys
- **Code Block Support**: Automatic detection and syntax highlighting for code snippets
- **Modern SwiftUI Interface**: Clean, intuitive macOS interface

## Screenshots

The app provides a clean interface with:
- Connection status indicator
- Audio level meter
- Live transcript display
- AI-generated responses with code highlighting
- API key configuration

## Requirements

- macOS 14.0 or later
- Xcode 15.0 or later
- OpenAI API key

## Installation

1. Clone the repository:
```bash
git clone <repository-url>
cd "Wild Notes 2"
```

2. Open the project in Xcode:
```bash
open "Wild Notes.xcodeproj"
```

3. Build and run the project (⌘+R)

## Configuration

### API Key Setup

1. **Get your OpenAI API key**:
   - Visit [OpenAI Platform](https://platform.openai.com/api-keys)
   - Create a new secret key
   - Copy the key (starts with `sk-`)

2. **Configure the API key**:
   - Launch the app
   - Click "Configure" next to "API Key Required"
   - Paste your API key in the secure field
   - Click "Save"

### Alternative Configuration Methods

The app supports multiple ways to configure your API key:

1. **Through the app interface** (recommended)
2. **Environment variable**: Set `OPENAI_API_KEY` in your shell
3. **Config file**: Create a `config.env` file in the project root:
   ```
   OPENAI_API_KEY=your-api-key-here
   ```

## Usage

1. **Start a meeting**:
   - Click the "Start" button
   - Grant microphone permissions when prompted
   - The app will begin recording and transcribing

2. **Monitor audio levels**:
   - Watch the blue audio meter to ensure good audio input
   - Adjust your microphone or speaking volume as needed

3. **View transcriptions**:
   - Real-time transcript appears in the "Transcript" section
   - AI responses appear in the "Answer" section with syntax highlighting

4. **End the meeting**:
   - Click "End meeting" to stop recording
   - All data is processed and displayed

## Code Block Features

The app automatically detects and highlights code blocks in AI responses:

- **Supported languages**: JavaScript, Swift, Python, HTML, CSS, JSON, and more
- **Syntax highlighting**: Keywords, strings, comments, and special characters
- **Copy functionality**: Click the copy button to copy code snippets
- **Monospace formatting**: Code blocks use monospace fonts for better readability

## Architecture

### Core Components

- **`ContentView.swift`**: Main UI and user interactions
- **`RealTimeClient.swift`**: WebSocket connection to OpenAI Realtime API
- **`AudioStreamer.swift`**: Audio capture and streaming
- **`StreamJoiner.swift`**: Audio stream processing
- **`ConfigManager.swift`**: API key management and configuration
- **`APIKeyConfigurationView.swift`**: Secure API key input interface

### Key Features

- **Real-time WebSocket communication** with OpenAI
- **Audio streaming** with level monitoring
- **Secure key storage** using UserDefaults
- **Syntax highlighting** with regex-based pattern matching
- **Responsive UI** with automatic scrolling

## Security

- API keys are stored securely in UserDefaults
- No hardcoded credentials in source code
- Secure text input for API key configuration
- Environment variable support for CI/CD

## Troubleshooting

### Common Issues

1. **"API Key Required" error**:
   - Ensure you've configured your OpenAI API key
   - Check that the key is valid and has sufficient credits

2. **Audio not working**:
   - Grant microphone permissions in System Preferences
   - Check your audio input device settings

3. **Connection issues**:
   - Verify your internet connection
   - Check OpenAI API status
   - Ensure your API key has Realtime API access

### Debug Information

The app provides console logging for debugging:
- API key loading status
- WebSocket connection events
- Audio stream status
- Code block detection

## Development

### Project Structure

```
Wild Notes/
├── ContentView.swift              # Main UI
├── RealTimeClient.swift          # OpenAI API client
├── AudioStreamer.swift           # Audio capture
├── StreamJoiner.swift            # Audio processing
├── ConfigManager.swift           # Configuration management
├── APIKeyConfigurationView.swift # API key UI
├── Item.swift                    # Data model
└── Assets.xcassets/              # App assets
```

### Building

1. Open `Wild Notes.xcodeproj` in Xcode
2. Select your target device or simulator
3. Build and run (⌘+R)

### Dependencies

- SwiftUI (iOS 14.0+)
- Foundation
- AVFoundation (for audio)
- Network (for WebSocket)

## Contributing

1. Fork the repository
2. Create a feature branch
3. Make your changes
4. Test thoroughly
5. Submit a pull request

## License

This project is licensed under the MIT License - see the LICENSE file for details.

## Support

For issues and questions:
1. Check the troubleshooting section
2. Review console logs for error messages
3. Open an issue on GitHub

## Acknowledgments

- OpenAI for the Realtime API
- Apple for SwiftUI and AVFoundation
- The open-source community for inspiration and tools
