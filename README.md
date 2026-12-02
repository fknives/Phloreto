# Phloreto

[Phloreto](https://phloreto.fomevod.bid) is a local-first desktop photo library that puts names to faces and keeps that knowledge with your photos.

Photos preserve moments.
Phloreto preserves the people in them: using face detection, names are stored next to the images so future generations can still tell who their grandparents, family and friends were.

Inspired by [Immich](https://immich.app/). Phloreto is an independent project and is not affiliated with Immich.

## What it does

- Opens a local photo folder and scans the images.
- Detects and groups faces on-device.
- Lets you name, pin, merge people and reassign faces to them.
- Lets you browse the library by person.
- Shows face boxes, image metadata and image details in the viewer.
- Supports JPG, PNG and WebP images in subfolders.
- Runs on Linux, macOS and Windows.

## Why

The library database lives in a hidden `.phloreto/` directory inside the selected photo folder.
Face data, names and assignments are stored there, so a normal backup of the photo folder keeps the people with the pictures.

No account, upload or cloud service is required. Your library stays local.

## Status

Phloreto is early software (0.1.0). The UI and storage schema may still change.

## License and notices

The source code is licensed under the
[Apache License 2.0](LICENSE.txt).

The bundled face models are MIT (YuNet) and Apache-2.0 (SFace); see [NOTICE](NOTICE).
Test-image credits are in [IMAGE_CREDITS.md](IMAGE_CREDITS.md).
