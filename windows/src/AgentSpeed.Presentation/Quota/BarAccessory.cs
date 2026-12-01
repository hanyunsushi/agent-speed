using AgentSpeed.Core;
using AgentSpeed.Core.Quota;
using AgentSpeed.Presentation.Cost;
using AgentSpeed.Presentation.Formatting;
using AgentSpeed.Presentation.Localization;
using AgentSpeed.Presentation.Settings;

namespace AgentSpeed.Presentation.Quota;

public enum BarQuotaPeriod { Automatic, FiveHour, SevenDay }

/// <summary>One optional readout in the taskbar slot after the speed rings.</summary>
public abstract record BarAccessory(string Spoken)
{
    public sealed record Balance(string Text) : BarAccessory(Text);
    public sealed record Quota(int? Percent, string Description) : BarAccessory(Description);

    public const string Balances = "balance";
    public const string Off = "off";

    public static string Key(SourceKind source) => DisplayText.SourceKey(source)["source.".Length..];

    public static SourceKind? Source(string? selection)
    {
        foreach (var source in QuotaSettings.Sources)
        {
            if (Key(source) == selection)
            {
                return source;
            }
        }

        return null;
    }

    public static string Choice(string? selection) =>
        selection == Off ? Off : Source(selection) is { } source ? Key(source) : Balances;

    public static BarAccessory? Read(AppSettings settings, QuotaState quota, Func<string?> balance, long nowMs,
        Localizer loc, CostDisplay? cost)
    {
        if (settings.BarAccessoryChoice == Off)
        {
            return null;
        }

        if (Source(settings.BarAccessoryChoice) is not { } source)
        {
            return balance() is { } text ? new Balance(text) : null;
        }

        var name = loc[DisplayText.SourceKey(source)];
        if (settings.ShowsQuota(source) && quota.Of(source) is { HasWindows: true } snapshot)
        {
            var lines = QuotaLines.Of(snapshot, nowMs, loc, estimates: new QuotaEstimateSource(quota, cost));
            var line = settings.BarQuotaPeriod switch
            {
                BarQuotaPeriod.FiveHour => lines.FirstOrDefault(l => l.Kind == QuotaWindowKind.FiveHour),
                BarQuotaPeriod.SevenDay => lines.FirstOrDefault(l => l.Kind == QuotaWindowKind.SevenDay),
                _ => lines.FirstOrDefault(),
            };
            if (line is not null)
            {
                return new Quota(line.Percent, $"{name}, {line.CardSpoken}");
            }
        }

        return new Quota(null, $"{name} —");
    }
}
