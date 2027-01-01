# Windows photo editor

Use **View → Workspace** to choose Standard, Framing, Colour,
Dithering, Compare, Batch or Minimal. Drag a divider to resize a pane.
**Save layout** stores one custom panel arrangement. Choose **Custom** to
restore it. **Standard** restores the default workstation arrangement.
**Comfortable controls** increases spacing for this session.

When space is limited the navigation rail collapses first. Narrow windows and
large text use compact editing controls. Expand the window to see both panes.
If the menu bar is hidden, press Ctrl+K or right-click and select Search commands.
Use **Tools → Settings** for application settings.

## Check an image

Leave Frame to inspect the proof. Use **View → Preview** to switch between Original, Adjusted and Rendered. Use **View → E Ink simulation** to toggle the frame estimate, or **View → Frame simulation** to change viewing distance and lighting. The status bar identifies the current stage.

| Stage | What you see |
| --- | --- |
| Original | The source cropped to the current frame |
| Adjusted | The prepared image immediately before the final rasterisation stage |
| Rendered | The output pixels without lighting simulation |
| Simulation | The frame estimate with the selected lighting and distance |

Hold the backslash key to glance at the source while editing. Use **View → Compare original and rendered**
for linked inspection, **View → Split comparison** to pin or clear an A/B reference,
and **View → Loupe** to enable the magnifier on hold. The preview tools are also
available by right-clicking the canvas, including when the menu bar is hidden.
Use **Image → Frame** to crop and **Image → Composition grid** to toggle the grid.
On 3.95 or later, live tool options are docked in the resizable inspector when space permits,
with a compact fallback. In the older split Quick/Pro editor (3.77–3.90),
**Tools → Options** opens the active section’s options.
An edit invalidates a previous inspection image. Check the view label again after changing the recipe.

The zoom multiplier is relative to the fitted image. The percentage presets
use physical display pixels at the current window size and Windows scale.
100% maps one output pixel to one screen pixel. Presets outside the available
inspection range are disabled. Select the preset again after moving the
window to a monitor with a different scale. Drag in the navigator below
the tool controls to move the inspected area.

## Adjust and compare

- Use the grid button beside a selector to browse previews in the inspector.
- Select **Show modified only** to review differences from the editor defaults.
- Enter a number or press Up or Down in a numeric field. Hold Shift for steps
  of ten. Escape cancels an uncommitted entry. Double-click a slider to reset it.
- Use **View → Dock history** and drag the horizontal divider to resize the timeline.
  Hover over an earlier step outside Frame to preview it. Long-press a step to
  give it a session label. Use History tools to save a project bookmark.
- When a profile would overwrite non-default values, check the proposed changes.
  Keeping tone adjustments preserves compatible brightness, saturation, contrast,
  exposure and clarity values. Undo reverses the profile application as one edit.

## Work on a collection

Click to open a project. Ctrl-click toggles selection and Shift-click selects
a range. Right-click a thumbnail for names, sorting, favourites, duplication
and batch preparation. With canvas focus, Page Up and Page Down move through
visible projects. The download icon identifies projects exported this session.

**Prepare favourites** applies selected groups from the current project to the
selected photos and creates rendered favourites. Target framing and local
corrections stay with each photo. The saved editable targets remain unchanged.
Check the completion count after a batch.

## Finish

| Shortcut | Action |
| --- | --- |
| Ctrl+S | Save the editable project, or export on the Ready screen |
| Ctrl+Shift+E | Export PNG |
| Ctrl+Enter | Finish editing, or start phone-assisted sending from Ready |

The Editor's File → Export PNG and File → Send to Skipper commands open an output review. Check the crop,
source resolution and unsimulated PNG before proceeding. Crop percentages are
estimates based on scale and frame proportions. They do not account for manual
offsets. Cancel to keep editing. Sending requires the usual phone and NFC steps.
