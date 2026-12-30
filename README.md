# Offline speech recognition integration

The Flutter editor currently contains the offline editing UI and local export scaffold.
For fully offline speech-to-text, package a compatible Sherpa-ONNX model with the app
(or download it once with the user's permission and store it locally).

Important implementation steps:
1. Select a Sherpa-ONNX model that explicitly supports Bengali and English.
2. Verify model license, model size, Android ABI support, and Windows runtime support.
3. Add platform-specific Sherpa-ONNX bindings (Android native library / Windows DLL).
4. Run recognition locally and return segments: start seconds, end seconds, text.
5. Add those segments to the Flutter caption timeline.

No cloud API is required for local recognition once the model and runtime are installed.
The current project does not yet bundle a speech model or native Sherpa runtime.
