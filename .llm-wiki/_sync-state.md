# Documentation impact

Scope: integrate the fork's measured TPS, TTFT, subscription settings, signing and replay
changes with its Windows packaging, update and relay history changes on `main`.
Public build/install/rollback instructions are owned by [Windows fork operations](../docs/windows-fork.md).
The [data flow](architecture/data-flow.md), [measurements](concepts/measurements.md) and
[Windows modules](modules/windows.md) cover the affected runtime contracts. The
[testing guide](guides/testing.md) points to the independent specification checks.

History cache versions remain 12 (Windows/macOS) and 7 (Linux). Private machine deployment
facts are not part of the committed documentation.

See [index](_index.md) and [schema](_schema.md).
