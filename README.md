# Tile Planner – Tile Layout Calculator (Batch 1)

An offline Android app (Flutter) that lays tiles out in a rectangular room,
clips every tile against the room walls, and tells you how many full tiles,
cut pieces and purchased tiles you need. No accounts, ads, Firebase or internet.

## What is in Batch 1

* Room and tile inputs, each field with its own unit (mm, cm, m, in, ft;
  fractions such as `3/4` or `5 1/2` are accepted).
* Grout spacing, vertical/horizontal tile direction.
* Positioning: **Fit to Wall** (left/right/top/bottom), **Center**, **Manual**
  (drag, arrow buttons with 1/5/10 cm steps, Center, Reset, Snap to wall, Lock).
* Visual simulator: room outline, full tiles, cut pieces, unused part of cut
  tiles outside the room, zoom, pan, tap a tile to see its size.
* Results: room area, full tiles, cut pieces and their sizes, whole tiles to
  buy, estimated waste.
* Saved projects, stored only on the phone.

## How the numbers are calculated

* All maths is in **millimetres** (`lib/engine/layout_engine.dart`, no Flutter code).
* The tile grid has one origin point. Tile *(col,row)* starts at
  `origin + index × (tile size + grout)`.
* Each tile rectangle is **intersected with the room rectangle**. No overlap =
  outside. Overlap equal to the whole tile = full. Anything else = cut piece,
  and the overlap rectangle is the real size of the piece.
* Grout lies only *between* tiles. Nothing is added outside the room, so a tile
  placed against a wall touches the wall.
* Fit to Wall keeps one wall fixed; moving only slides the layout along that wall.
* Center chooses between "a tile in the middle" and "a grout joint in the
  middle" (whichever gives larger, more balanced edge pieces).

### Tiles to buy (read this)

*Whole tiles to buy* = full tiles + cut pieces, i.e. each cut piece is assumed
to need its own tile. **Offcut reuse is not optimised.** The summary also shows
the theoretical lowest count if every offcut were reused perfectly; real jobs
rarely get there. Add your own allowance for breakage.

### Known limits (Batch 1)

* Rectangular rooms and straight (grid) layouts only.
* One piece per tile; two pieces from one tile (e.g. two thin strips) are not combined.
* Layout only changes by moving/centering/snapping; no brick-bond offset yet.

## Folder structure

```
lib/
  main.dart, app.dart
  core/       units.dart, format.dart, validation.dart
  models/     geometry, specs, layout_settings, layout_result, measurement, tile_project
  engine/     layout_engine.dart        (all geometry, unit-tested)
  storage/    project_store.dart        (saves on the phone)
  widgets/    measurement_input, layout_painter, simulator_canvas,
              position_controls, result_summary, piece_info_card
  screens/    home, project (inputs), simulator, projects_list
test/         units_test, layout_engine_test, storage_test
.github/workflows/build.yml
```

Packages: `shared_preferences` only (local storage). Drawing uses Flutter's own
`CustomPainter`, so no extra drawing package is needed. A PDF package can be
added in a later batch.

## Build with GitHub only (no computer tools needed)

1. Create a free GitHub account and a **new repository**.
2. In the repository choose **Add file → Upload files** and upload
   `tile_planner.zip` (keep it as a zip).
3. Choose **Add file → Create new file**, type the name
   `.github/workflows/build.yml`, paste the contents of the `build.yml` I gave
   you, and commit.
4. Open the **Actions** tab. The workflow "Build Tile Planner" starts by itself
   (or press **Run workflow**). Wait about 5–10 minutes.
5. Open the finished run, scroll to **Artifacts**, download `tile-planner-apk`
   (a zip containing `app-release.apk`), unzip it, and open the APK on your
   phone (allow "install unknown apps" for your browser/files app).
6. `tile-planner-aab` is the Google Play bundle. For Play you will later need
   your own signing key; the default build is signed with a debug key.

The workflow has two jobs: **test** (analysis + unit tests) and **build**
(APK + AAB). They are independent, so you still get an APK even if a test
fails. A red **test** job means a test or code problem I need to fix.

## Build on a computer instead

```
flutter create --platforms=android --org com.tileplanner --project-name tile_planner _scaffold
cp -r _scaffold/android android && rm -rf _scaffold
flutter pub get
flutter test
flutter build apk --release
flutter build appbundle --release
```

## Honest status

This code was written without Flutter available in my environment, so
**it has not been compiled and the Dart tests have not been run.** The
geometry algorithm and the expected numbers in the tests were cross-checked
with an equivalent Python version, but the first GitHub run is the real test.
If it fails, send me the error text from the Actions log and I will fix it.
