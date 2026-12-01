# Documentation impact

The extra readout in the macOS menu bar and Windows taskbar reuses the dashboard's local quota
readouts or the existing Sub 4 Tokens balance in the same slot. The macOS quota uses the speed-ring
painter with the numeric percent value centered in the ring in both the menu bar and the settings preview.
The source choice and quota period control the reading. Balance text uses native Core Text attributes.

Behavior and settings are documented in the [balance guide](../docs/fork-subscription-balances.md#extra-readout),
[measurements](concepts/measurements.md), and [Windows modules](modules/windows.md).
The macOS rendering regression check is linked from [testing](guides/testing.md).
Install, update, and rollback instructions remain in [Windows fork operations](../docs/windows-fork.md).
Local link targets and index coverage passed for all 11 wiki pages.

See [index](_index.md) and [schema](_schema.md).

Windows parity: `TaskbarRenderer` uses the same compact quota ring for horizontal and vertical
taskbars. `BarAccessory` distinguishes balance text from available or unavailable quota, and the
quota value changes without resizing the widget. `TaskbarBlocksTests` verifies both orientations.
