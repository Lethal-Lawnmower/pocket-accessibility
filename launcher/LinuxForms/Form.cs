using System.Drawing;

namespace System.Windows.Forms;

/// <summary>A window.  ShowDialog blocks its caller, as on Windows, by running a main loop of its own.</summary>
public abstract class Form : DockingControl
{
    private readonly Gtk.Window window;
    private bool modal, closing, altAlone;
    private FormWindowState windowState;

    protected Form() : this(new Gtk.Window(Gtk.WindowType.Toplevel), new Gtk.Box(Gtk.Orientation.Vertical, 0)) { }

    private Form(Gtk.Window window, Gtk.Box holder) : base(window, holder)
    {
        this.window = window;
        window.Add(holder);
        holder.Show();
        window.DeleteEvent += (_, args) =>
        {
            args.RetVal = true; // Close decides
            Close();
        };
        window.KeyPressEvent += OnKeyPress;
        window.KeyReleaseEvent += OnKeyRelease;
    }

    internal bool IsShown { get; private set; }
    internal Gtk.Window Window => window;
    internal Gtk.Widget? FocusedWidget => window.Focus;

    public AutoScaleMode AutoScaleMode { get; set; }
    public AutoSizeMode AutoSizeMode { get; set; }
    public FormStartPosition StartPosition { get; set; }
    public bool MinimizeBox { get; set; } = true;
    public bool MaximizeBox { get; set; } = true;
    public bool KeyPreview { get; set; }
    public Button? AcceptButton { get; set; }
    public Button? CancelButton { get; set; }
    public MenuStrip? MainMenuStrip { get; set; }
    public Control? ActiveControl { get; set; }
    public DialogResult DialogResult { get; set; }

    public new Padding Padding
    {
        get => base.Padding;
        set
        {
            base.Padding = value;
            Holder.BorderWidth = (uint)value.Left;
        }
    }

    public Size ClientSize
    {
        get => base.Size;
        set => window.SetDefaultSize(value.Width, value.Height);
    }

    public override Size MinimumSize
    {
        get => base.MinimumSize;
        set
        {
            base.MinimumSize = value;
            Holder.SetSizeRequest(value.Width, value.Height);
        }
    }

    public override string Text
    {
        get => window.Title ?? "";
        set => window.Title = value;
    }

    /// <summary>
    /// Out of the way while a game runs.  Hidden rather than minimised: Wayland lets no program
    /// bring back its own minimised window, but one shown again comes to the front with focus.
    /// </summary>
    public FormWindowState WindowState
    {
        get => windowState;
        set
        {
            if (windowState == value) return;
            windowState = value;
            if (value == FormWindowState.Minimized) window.Hide();
            else window.Show();
        }
    }

    public event EventHandler? Shown;
    public event FormClosingEventHandler? FormClosing;
    public event FormClosedEventHandler? FormClosed;

    public void Activate() => window.Present();

    public void Show()
    {
        if (StartPosition == FormStartPosition.CenterScreen) window.SetPosition(Gtk.WindowPosition.Center);
        IsShown = true;
        (ActiveControl ?? Controls.FirstOrDefault(control => control.Inner.CanFocus))?.Focus();
        window.Present();
        GLib.Idle.Add(() =>
        {
            Shown?.Invoke(this, EventArgs.Empty);
            return false;
        });
    }

    public DialogResult ShowDialog(IWin32Window? owner)
    {
        if (OwnerWindow(owner) is Gtk.Window parent)
        {
            window.TransientFor = parent;
            window.SetPosition(Gtk.WindowPosition.CenterOnParent);
        }
        modal = true;
        window.Modal = true;
        Show();
        Gtk.Application.Run();
        return DialogResult;
    }

    internal static Gtk.Window? OwnerWindow(IWin32Window? owner) => (owner as Control)?.FindForm()?.window;

    internal void EndDialog(DialogResult result)
    {
        if (!modal) return;
        DialogResult = result;
        Close();
    }

    public void Close()
    {
        if (closing || IsDisposed || !IsShown) return;
        closing = true;
        var args = new FormClosingEventArgs();
        try
        {
            FormClosing?.Invoke(this, args);
        }
        finally
        {
            closing = false;
        }
        if (args.Cancel) return;
        IsShown = false;
        window.Hide();
        FormClosed?.Invoke(this, EventArgs.Empty);
        if (modal) Gtk.Application.Quit(); // ShowDialog returns; its caller disposes the window
        else Dispose();
    }

    /// <summary>Focus on the first control that can take it, when the one that had it cannot.</summary>
    internal void FocusSomething() => window.ChildFocus(Gtk.DirectionType.TabForward);

    private IEnumerable<Control> FocusedControls()
    {
        var path = new HashSet<IntPtr>();
        for (Gtk.Widget? at = window.Focus; at != null; at = at.Parent) path.Add(at.Handle);
        Control? found = this;
        while (found != null)
        {
            yield return found;
            found = found.Controls.FirstOrDefault(child => path.Contains(child.Outer.Handle));
        }
    }

    [GLib.ConnectBefore]
    private void OnKeyPress(object sender, Gtk.KeyPressEventArgs args)
    {
        Gdk.EventKey press = args.Event;
        altAlone = press.Key is Gdk.Key.Alt_L;
        bool control = press.State.HasFlag(Gdk.ModifierType.ControlMask);
        bool shift = press.State.HasFlag(Gdk.ModifierType.ShiftMask);
        bool alt = press.State.HasFlag(Gdk.ModifierType.Mod1Mask);
        List<Control> path = FocusedControls().ToList();
        Control focused = path[^1];

        var key = new KeyEventArgs(KeyOf(press.Key), control, shift, alt);
        if (KeyPreview) RaiseKeyDown(key);
        if (!key.Handled && focused != this) focused.RaiseKeyDown(key);
        args.RetVal = key.Handled || (!alt && UseKey(press, control, shift, path, focused));
    }

    /// <summary>What Windows does with a key that GTK would not; true when used.</summary>
    private bool UseKey(Gdk.EventKey press, bool control, bool shift, List<Control> path, Control focused)
    {
        switch (press.Key)
        {
            case Gdk.Key.Return or Gdk.Key.KP_Enter when !control:
                if (focused is Button) return false;
                if (focused is TextBox { Multiline: true, ReadOnly: false }) return false;
                if (focused is ComboBox && AcceptButton == null) return false;
                AcceptButton?.PerformClick();
                return true;
            case Gdk.Key.Escape when CancelButton != null:
                CancelButton.PerformClick();
                return true;
            case Gdk.Key.Tab or Gdk.Key.ISO_Left_Tab when control:
                TabControl? tabs = path.OfType<TabControl>().LastOrDefault();
                tabs?.Step(shift ? -1 : 1);
                return tabs != null;
        }
        if (focused is not ListBox list || control) return false;
        if (list.HandleKey(press.Key)) return true;
        char letter = (char)Gdk.Keyval.ToUnicode(press.KeyValue);
        return letter > ' ' && list.TypeAhead(letter);
    }

    /// <summary>Alt pressed and let go by itself opens the menu.</summary>
    private void OnKeyRelease(object sender, Gtk.KeyReleaseEventArgs args)
    {
        bool open = altAlone && args.Event.Key == Gdk.Key.Alt_L && MainMenuStrip != null;
        altAlone = false;
        if (open) MenuKey.Press(window, args.Event);
    }

    private static Keys KeyOf(Gdk.Key key) => key switch
    {
        Gdk.Key.Return or Gdk.Key.KP_Enter => Keys.Enter,
        Gdk.Key.Escape => Keys.Escape,
        Gdk.Key.Delete or Gdk.Key.KP_Delete => Keys.Delete,
        Gdk.Key.Tab or Gdk.Key.ISO_Left_Tab => Keys.Tab,
        Gdk.Key.s or Gdk.Key.S => Keys.S,
        Gdk.Key.y or Gdk.Key.Y => Keys.Y,
        Gdk.Key.z or Gdk.Key.Z => Keys.Z,
        _ => Keys.None,
    };
}
