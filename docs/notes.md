# Notes in reDiceable 3.1.0

On reMarkable 2 software **3.29.2.1**, Notes uses the tablet’s native pen input and an opaque-white hardware eraser. Native notebooks remain a separate option managed by reMarkable. This renderer is not yet supported on Paper Pro; its existing 2.4.9 beta.36 download remains available.

## Write and organize

Notes is the default main-nav view for a new installation. In **… → Settings/Backup**, below the refresh options, choose **Notes**, **Typed notes** or **Native notes**. An explicitly saved choice is preserved on upgrades. The other views remain in the ellipsis menu.

Select **+ SESSION**, enter a name, then tap **CREATE**. Cancel leaves your sessions unchanged. Each character has its own sessions. Opening Notes again returns to your last selected session.

The top-left menu offers Back to Sessions, session rename, thickness (1, 2, 3, 5 or 8), Previous/Next Page, Add Page and Delete Current Page. Finger swipes change pages. Swiping past the last page shows **+ PAGE** for three seconds. The session grid includes name search; tap Search to apply it. Long-press thumbnails to select sessions, then rename one or delete selected sessions with confirmation.

## Page backgrounds

In the notes menu, **PAGE BACKGROUND** offers **Blank**, **Ruled**, **Wide ruled** and **Graph**. Ruled options have different line spacing and a notebook margin; the grid has darker major lines. The choice applies only to the current page and is saved with it. In **Settings/Backup → Default notes paper**, choose the background for newly added pages and the first page of new sessions. This device-wide default does not alter existing pages; they keep their individual choices. Change the background whenever you want, including after writing or reopening the page.

Erased writing stays removed after refreshing, returning to Sessions and reopening the page. On saved-image pages, eraser completion briefly pauses input while the updated ink checkpoint is adopted; PNG encoding follows in the background. Ordinary pen-up does not replace the writing.

The pattern is rendered separately from the ink and restored over opaque-white eraser edits without lightening black writing. Saved ink images exclude the known paper pixels, so changing back to Blank does not keep the old rules/grid. Changing a background does not rescale or move the writing, or change other pages or characters.

## Saving and backups

Ink checkpoints are captured outside the UI process and encoded to PNG in the background. Opening the menu does not wait for PNG compression. Navigation waits for a safe checkpoint when the page has changed. A checkpoint that has not yet finished encoding is held temporarily in RAM-backed storage: a full tablet reboot or power loss during that interval can lose those newest edits. Let saving finish before restarting the tablet.

Handwritten session images and indexes live under:

```
/home/root/.local/share/Diceleaf/Diceleaf/native-notes/
```

**Character JSON export/import does not include these images.** With the app closed and saving finished, back up the entire `native-notes` folder together with your character files. The installer keeps a private rollback copy of the full app data directory before upgrading. Native reMarkable notebooks have their own reMarkable sync/backup process.

Existing typed notes are preserved. Older stroke-based beta handwriting data is retained in the character save but is not automatically converted into the new image sessions.

## Implementation and validation

The capture worker verifies the exact supported firmware, reads bounded display pixels read-only, restores pixels behind the floating controls, and writes image/index files atomically. It never invokes Qt item/layer capture inside the live tablet UI. The native manager remains firmware-owned across navigation and garbage collection.

Validated on the development RM2 with writing, erasing, saved-page reopen, menu/page transitions and repeated Notes → Inventory → Notes returns. Automated checks cover named-session cancellation and creation, persistence, page operations, masks, framebuffer bounds, input, swipes and repeated full-app navigation with garbage collection. Firmware updates require renewed compatibility checks.
