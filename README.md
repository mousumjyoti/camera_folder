# Camera Folder App

A Flutter application that allows you to organize photos in nested folders, take clear document photos, and crop them before saving.

## Features

- **Nested Folders**: Create unlimited layers of folders to organize your photos.
- **Camera Integration**: Take photos directly inside any folder.
- **Document Mode**: Toggle "Document Mode" in the camera to apply a high-contrast grayscale filter for clear document scans.
- **Image Cropping**: Crop and rotate images before saving them.
- **File Management**: View and delete photos and folders.

## Getting Started

1.  **Prerequisites**: Ensure you have Flutter installed and an Android device/emulator connected.
2.  **Install Dependencies**:
    ```bash
    flutter pub get
    ```
3.  **Run the App**:
    ```bash
    flutter run
    ```

## Permissions

The app requires the following permissions on Android:
- Camera
- Storage (Read/Write)

## Tech Stack

- **Flutter**: UI Framework
- **camera**: For taking photos
- **path_provider**: For file system access
- **image_cropper**: For cropping UI
- **image**: For image processing (filters)
- **permission_handler**: For managing permissions
