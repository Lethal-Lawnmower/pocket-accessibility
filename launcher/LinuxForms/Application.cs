using System.Collections.Concurrent;

namespace System.Windows.Forms
{
    /// <summary>The GTK main loop behind the Windows Forms names.</summary>
    public static class Application
    {
        private static bool initialised;

        internal static void Initialise()
        {
            if (initialised) return;
            initialised = true;
            GLib.Global.ProgramName = "pocket-accessibility";
            GLib.Global.ApplicationName = "Pocket Accessibility";
            Gtk.Application.Init();
            // await in a button's handler must come back to the window's thread
            SynchronizationContext.SetSynchronizationContext(new MainLoopContext());
            GLib.ExceptionManager.UnhandledException += args =>
            {
                args.ExitApplication = false;
                var error = args.ExceptionObject as Exception;
                Console.Error.WriteLine(error);
                MessageBox.Show(null, error?.GetBaseException().Message ?? "Something went wrong.", "Pocket Accessibility",
                    MessageBoxButtons.OK, MessageBoxIcon.Error);
            };
        }

        /// <summary>Shows the main window and runs until it closes.</summary>
        public static void Run(Form mainForm)
        {
            Initialise();
            mainForm.FormClosed += (_, _) => Gtk.Application.Quit();
            mainForm.Show();
            Gtk.Application.Run();
        }

        /// <summary>Runs work on the window's thread, in the order it was sent.</summary>
        private sealed class MainLoopContext : SynchronizationContext
        {
            private readonly Thread owner = Thread.CurrentThread;
            private readonly ConcurrentQueue<(SendOrPostCallback Callback, object? State)> waiting = new();

            public override void Post(SendOrPostCallback callback, object? state)
            {
                waiting.Enqueue((callback, state));
                GLib.Idle.Add(() =>
                {
                    if (waiting.TryDequeue(out var next)) next.Callback(next.State);
                    return false;
                });
            }

            public override void Send(SendOrPostCallback callback, object? state)
            {
                if (Thread.CurrentThread == owner)
                {
                    callback(state);
                    return;
                }
                using var done = new ManualResetEventSlim();
                Post(_ => { try { callback(state); } finally { done.Set(); } }, null);
                done.Wait();
            }

            public override SynchronizationContext CreateCopy() => this;
        }
    }
}

namespace System.Windows.Forms
{
    /// <summary>
    /// Runs a click's work once GTK is done with the click.  A screen reader presses a button
    /// through D-Bus, and a dialog opened inside that call would leave it without an answer,
    /// and the whole program unreadable, until the dialog closed.
    /// </summary>
    internal static class Later
    {
        public static void Run(Action work) => GLib.Idle.Add(() =>
        {
            work();
            return false;
        });
    }
}

/// <summary>What the Windows Forms SDK generates for a program; here, starting GTK.</summary>
public static class ApplicationConfiguration
{
    public static void Initialize() => System.Windows.Forms.Application.Initialise();
}
