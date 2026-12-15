# App screenshots

Captured from reDiceable 1.4.1 running at 1404 × 1872 on reMarkable 2, using the generated demonstration character **Rowan Ash**. Each image shows the first page of its pane. These are app renders, not photographs.

- [Sheet](sheet.png)
- [Combat](combat.png)
- [Spells](spells.png)

The capture tool creates an isolated temporary character, verifies that the compact SAVE buttons open the saving-throw dialog without rolling an ability check, validates pagination, and saves the three images. It does not read an existing character save. The demo configuration is illustrative and is not installed as a default character.

To reproduce with the compatible SDK and installed app, build the rediceable-screenshots CMake target and run it on the tablet with:

    LD_LIBRARY_PATH=/home/root/xovi/exthome/appload/diceleaf/native QT_QUICK_BACKEND=software ./rediceable-screenshots -platform offscreen

Images are written to /home/root/apps/diceleaf/public-screenshots/. Copy only sheet.png, combat.png, and spells.png into this directory. Source: [screenshots.cpp](../../app/screenshots.cpp).
