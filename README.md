# AgriSight mobile app

Flutter starter for offline crop-image classification and localized advisory.
The app does not make network requests. Scan history and the farmer profile
remain on the device.

## Run

1. Install Flutter and the Android/iOS toolchains.
2. Generate the native runner folders from this source-only workspace with
   `flutter create --project-name agrisight --platforms=android,ios .`.
3. Set Android's `minSdk` to 24 in the generated app Gradle file. For iOS,
   add `NSCameraUsageDescription` and `NSPhotoLibraryUsageDescription` to
   `ios/Runner/Info.plist`.
4. Put the trained TensorFlow Lite model at `assets/model/model.tflite`.
5. Replace `assets/model/labels.txt` with one model output label per line, in
   the exact order used by the model.
6. Add agronomist-verified treatment and estimated-cost entries to
   `assets/advisories/advisories.json`. The disease keys must match labels
   exactly. Example:

   ```json
   {
     "diseases": {
       "Maize rust": {
         "en": {
           "treatment": "Add verified English treatment guidance here.",
           "estimated_cost": "GHS 0-0",
           "audio": "maize_rust"
         },
         "tw": {
           "treatment": "Add verified Twi treatment guidance here.",
           "estimated_cost": "GHS 0-0",
           "audio": "maize_rust"
         },
         "ee": {
           "treatment": "Add verified Ewe treatment guidance here.",
           "estimated_cost": "GHS 0-0",
           "audio": "maize_rust"
         },
         "ha": {
           "treatment": "Add verified Hausa treatment guidance here.",
           "estimated_cost": "GHS 0-0",
           "audio": "maize_rust"
         }
       }
     }
   }
   ```

   Omit languages for which a verified translation is not available. Costs
   should state the relevant unit or area.
7. Put matching recordings at `assets/audio/<language>/<audio>.mp3`, where
   language is `en`, `tw`, `ee`, or `ha`.
8. Run `flutter pub get` and `flutter run`.

## Model expectations

The classifier reads input height/width from the TFLite model and currently
supports a float32 `[1, height, width, 3]` RGB input normalized to `[0, 1]`,
and a float32 class-score output whose final dimension matches `labels.txt`.
Confirm this preprocessing and output convention against the training/export
pipeline before deployment. Unsupported tensor shapes/types are reported in
the app rather than silently producing a diagnosis.

The confidence filter defaults to 60%. A result below the selected threshold
is marked uncertain and is not presented as a disease diagnosis.
