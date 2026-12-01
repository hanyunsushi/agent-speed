using System.Collections.Immutable;
using AgentSpeed.Core;
using AgentSpeed.Core.Quota;
using AgentSpeed.Presentation.Localization;
using AgentSpeed.Presentation.Quota;
using AgentSpeed.Presentation.Settings;

namespace AgentSpeed.Presentation.Tests.Quota;

public sealed class BarAccessoryTests
{
    private const long Now = 1794338773000;
    private static readonly Localizer En = new(Localizer.LoadEmbeddedTable(), LanguageCodes.En);

    [Fact]
    public void SourceUsesDashboardQuotaInsteadOfBalanceAndRespectsQuotaSettings()
    {
        var snapshot = new QuotaSnapshot(SourceKind.Codex, Now,
        [
            QuotaWindow.Of(QuotaWindowKind.SevenDay, 41, Now + 1800_000),
            QuotaWindow.Of(QuotaWindowKind.FiveHour, 5, Now + 1800_000),
        ]);
        var state = QuotaState.Empty with { Snapshots = ImmutableDictionary<SourceKind, QuotaSnapshot>.Empty.Add(snapshot.Source, snapshot) };
        var settings = AppSettings.Default with { BarAccessoryChoice = BarAccessory.Key(SourceKind.Codex) };

        BarAccessory? Read(AppSettings s) => BarAccessory.Read(s, state, () => "Subscription $25", Now, En, null);

        Assert.Equal("Subscription $25", Assert.IsType<BarAccessory.Balance>(Read(AppSettings.Default)).Text);
        Assert.Null(Read(settings with { BarAccessoryChoice = BarAccessory.Off }));
        var automatic = Assert.IsType<BarAccessory.Quota>(Read(settings));
        Assert.Equal(5, automatic.Percent);
        Assert.StartsWith("Codex,", automatic.Spoken, StringComparison.Ordinal);
        Assert.Contains("5% used", automatic.Spoken, StringComparison.Ordinal);
        Assert.Equal(41, Assert.IsType<BarAccessory.Quota>(Read(settings with { BarQuotaPeriod = BarQuotaPeriod.SevenDay })).Percent);
        var disabled = Assert.IsType<BarAccessory.Quota>(Read(settings with { Quota = settings.Quota with { Codex = false } }));
        Assert.Null(disabled.Percent);
        Assert.Equal("Codex —", disabled.Spoken);
        var missing = Assert.IsType<BarAccessory.Quota>(BarAccessory.Read(settings, QuotaState.Empty, () => "Subscription $25", Now, En, null));
        Assert.Equal(disabled, missing);
    }

    [Fact]
    public void ChoiceAndPeriodRoundTripWithoutChangingOlderDefaults()
    {
        var settings = AppSettings.Default with
        {
            BarAccessoryChoice = BarAccessory.Key(SourceKind.ClaudeDesktop),
            BarQuotaPeriod = BarQuotaPeriod.SevenDay,
        };
        var loaded = SettingsSerializer.Deserialize(SettingsSerializer.Serialize(settings));
        Assert.Equal(settings.BarAccessoryChoice, loaded.BarAccessoryChoice);
        Assert.Equal(settings.BarQuotaPeriod, loaded.BarQuotaPeriod);
        Assert.Equal(BarAccessory.Balances, SettingsSerializer.Deserialize("""{"taskbar":{}}""").BarAccessoryChoice);
        Assert.Equal(BarAccessory.Balances,
            SettingsSerializer.Deserialize("""{"taskbar":{"accessory":"opencode"}}""").BarAccessoryChoice);
    }
}
