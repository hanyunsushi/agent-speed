# Measurements

`SpeedMath.TryGetSpeedInterval` validates request timing (no more than 15 minutes), then uses
first content when it lies between request start and completion. Unknown or invalid first content
falls back to request start. A positive interval is required; no 500 ms minimum is applied.

TTFT is first content minus request start and is shown separately in the speed popup rather than
on the speed rings. `MeasuredRateWindow` uses completed, observed decode intervals over 30 seconds:
each agent's rate is its token total divided by its decode time; the display shows the sum and
arithmetic mean of the contributing agents. The latest measured window also drives replay status
until it expires; a fully idle replay returns to standby.

`CodexTelemetry` consumes local OTLP events to measure Codex request start, first token, and
completion independently of transcript write time.

The menu bar/taskbar slot after the speed rings can show Sub 4 Tokens, a local source's dashboard
quota, or nothing. The quota readout keeps the Sources section's used percentage and estimate
marker. Its optional window filter never substitutes another quota or the balance on missing data.
See [extra readout](../../docs/fork-subscription-balances.md#extra-readout).

History analysis version 12 (Windows/macOS) and 7 (Linux) invalidate cached analysis when upgrading from request-duration builds;
available logs are reanalysed. The bundled Linux relay uses the same positive decode durations.
`spec/tools/perf_score_cases.py` derives hand-checked performance expectations;
`spec/tools/report_perf_score.py` independently checks reporting statistics. Devin/Qoder fixture
generators compute history totals using the same specification, without calling the C# implementation.

See [metrics](../../spec/METRICS.md), [modules](../modules/windows.md) and [testing](../guides/testing.md).
