namespace PocketLauncher;

/// <summary>
/// The few things that differ between Windows and Linux.  Everything else in the launcher and
/// the updater is the same source on both (docs/access/launcher.md, "Linux").
/// </summary>
internal static class Platform
{
    public static bool IsWindows => OperatingSystem.IsWindows();

    /// <summary>Prism's library, as PrismBackend.lua names it.</summary>
    public static string PrismFile => IsWindows ? "prism.dll" : "libprism.so";

    /// <summary>The third-party notices for this system's package.</summary>
    public static string NoticesFile => IsWindows ? "THIRD-PARTY-NOTICES.txt" : "THIRD-PARTY-NOTICES.linux.txt";

    /// <summary>One of our programs' file names.</summary>
    public static string Program(string name) => IsWindows ? name + ".exe" : name;

    /// <summary>
    /// LÖVE in the packaged folder.  On Linux it is love2d.org's AppImage, unpacked, whose
    /// AppRun finds the libraries that come with it.
    /// </summary>
    public static string PackagedLove => IsWindows ? Path.Combine("love", "love.exe") : Path.Combine("love", "AppRun");

    /// <summary>Where an installed LÖVE may be.</summary>
    public static IEnumerable<string> InstalledLove()
    {
        if (IsWindows)
        {
            yield return Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ProgramFiles), "LOVE", "love.exe");
            yield break;
        }
        foreach (string dir in (Environment.GetEnvironmentVariable("PATH") ?? "").Split(':', StringSplitOptions.RemoveEmptyEntries))
        {
            yield return Path.Combine(dir, "love");
        }
    }

    /// <summary>The build whose standard streams work when redirected: on Windows a separate program.</summary>
    public static string ConsoleLove(string loveExe) =>
        IsWindows ? Path.Combine(Path.GetDirectoryName(loveExe) ?? "", "lovec.exe") : loveExe;

    /// <summary>
    /// The folder an unfused LÖVE game keeps its save folders in: %APPDATA%\LOVE, or
    /// $XDG_DATA_HOME/love, which is ~/.local/share/love unless the player changed it.
    /// </summary>
    public static string LoveSaveRoot => IsWindows
        ? Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.ApplicationData), "LOVE")
        : Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData), "love");
}
