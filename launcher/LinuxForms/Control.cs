using System.Collections;
using System.Drawing;
using System.Windows.Forms.Automation;

namespace System.Windows.Forms;

/// <summary>
/// A Windows Forms control over a GTK widget.  <see cref="Outer"/> is what a container packs
/// (a scrolled frame, for a list) and <see cref="Inner"/> is what takes focus and carries the
/// accessible name.
/// </summary>
public abstract class Control : IWin32Window, IDisposable
{
    private string? accessibleName, accessibleDescription;
    private bool visible = true;
    private Size size, minimumSize;
    private Padding margin;

    internal Gtk.Widget Outer { get; }
    internal virtual Gtk.Widget Inner { get; }

    private protected Control(Gtk.Widget outer, Gtk.Widget? inner = null)
    {
        Outer = outer;
        Inner = inner ?? outer;
        Controls = new ControlCollection(this);
        // Hidden and shown one by one, never by a container's ShowAll.
        if (outer is not Gtk.Window) outer.ShowAll();
        outer.NoShowAll = true;
        (inner ?? outer).FocusOutEvent += (_, _) => RaiseLeaveIfFocusMoved();
    }

    public ControlCollection Controls { get; }
    public Control? Parent { get; internal set; }
    public string Name { get; set; } = "";
    public object? Tag { get; set; }
    public bool TabStop { get; set; } = true;
    public bool AutoSize { get; set; }
    public DockStyle Dock { get; set; }
    public Size MaximumSize { get; set; }
    public bool IsDisposed { get; private set; }
    public bool IsHandleCreated => !IsDisposed && FindForm() is { IsShown: true };
    public AccessibleObject AccessibilityObject => new(this);

    public virtual string Text { get; set; } = "";

    public Padding Padding { get; set; }

    public Padding Margin
    {
        get => margin;
        set
        {
            margin = value;
            Outer.MarginStart = value.Left;
            Outer.MarginTop = value.Top;
            Outer.MarginEnd = value.Right;
            Outer.MarginBottom = value.Bottom;
        }
    }

    public int Width
    {
        get => size.Width;
        set => Size = new Size(value, size.Height);
    }

    public int Height
    {
        get => size.Height;
        set => Size = new Size(size.Width, value);
    }

    public virtual Size Size
    {
        get => size;
        set
        {
            size = value;
            Outer.SetSizeRequest(value.Width > 0 ? value.Width : -1, value.Height > 0 ? value.Height : -1);
        }
    }

    public virtual Size MinimumSize
    {
        get => minimumSize;
        set => minimumSize = value;
    }

    public string? AccessibleName
    {
        get => accessibleName;
        set
        {
            accessibleName = value;
            ApplyAccessibleName();
        }
    }

    public string? AccessibleDescription
    {
        get => accessibleDescription;
        set
        {
            accessibleDescription = value;
            ApplyAccessibleName();
        }
    }

    private protected virtual void ApplyAccessibleName()
    {
        if (accessibleName != null) Inner.Accessible.Name = accessibleName;
        if (accessibleDescription != null) Inner.Accessible.Description = accessibleDescription;
    }

    public virtual bool Visible
    {
        get => visible;
        set
        {
            visible = value;
            bool hadFocus = !value && ContainsFocus;
            Outer.Visible = value;
            if (hadFocus) FindForm()?.FocusSomething();
        }
    }

    public bool Enabled
    {
        get => Outer.Sensitive;
        set
        {
            if (Outer.Sensitive == value) return;
            bool hadFocus = !value && ContainsFocus;
            Outer.Sensitive = value;
            // Windows moves the focus on from a control that is switched off; GTK drops it.
            if (hadFocus) FindForm()?.FocusSomething();
        }
    }

    public bool Focused => FindForm()?.FocusedWidget is Gtk.Widget focused && (focused == Inner || focused == Outer);

    public bool ContainsFocus
    {
        get
        {
            for (Gtk.Widget? at = FindForm()?.FocusedWidget; at != null; at = at.Parent)
            {
                if (at == Outer) return true;
            }
            return false;
        }
    }

    public virtual bool Focus()
    {
        if (IsDisposed || !Inner.IsSensitive) return false;
        Inner.GrabFocus();
        return true;
    }

    public event EventHandler? Click;
    public event EventHandler? DoubleClick;
    public event EventHandler? TextChanged;
    public event EventHandler? Leave;
    public event KeyEventHandler? KeyDown;

    private protected void RaiseClick() => Click?.Invoke(this, EventArgs.Empty);
    private protected void RaiseDoubleClick() => DoubleClick?.Invoke(this, EventArgs.Empty);
    private protected void RaiseTextChanged() => TextChanged?.Invoke(this, EventArgs.Empty);
    internal void RaiseKeyDown(KeyEventArgs args) => KeyDown?.Invoke(this, args);

    /// <summary>A widget also loses focus when its whole window does, which is not leaving it.</summary>
    private protected void RaiseLeaveIfFocusMoved()
    {
        if (Leave != null && !IsDisposed && !ContainsFocus) Leave.Invoke(this, EventArgs.Empty);
    }

    public Form? FindForm()
    {
        Control? at = this;
        while (at != null && at is not Form) at = at.Parent;
        return at as Form;
    }

    public void BeginInvoke(Delegate method) => GLib.Idle.Add(() =>
    {
        method.DynamicInvoke();
        return false;
    });

    public void SuspendLayout() { }
    public void ResumeLayout() { }

    /// <summary>Puts a new child's widget into this one's.</summary>
    internal virtual void ChildAdded(Control child) => throw new NotSupportedException($"{GetType().Name} holds no controls.");

    internal virtual void ChildRemoved(Control child)
    {
        if (child.Outer.Parent is Gtk.Container holder) holder.Remove(child.Outer);
    }

    public void Dispose()
    {
        if (IsDisposed) return;
        IsDisposed = true; // first: taking widgets apart must not run the program's handlers
        Dispose(true);
        GC.SuppressFinalize(this);
    }

    protected virtual void Dispose(bool disposing)
    {
        foreach (Control child in Controls.ToList()) child.Dispose();
        Parent?.Controls.Forget(this);
        Outer.Destroy();
    }

    /// <summary>A control's children, in tab order.</summary>
    public sealed class ControlCollection(Control owner) : IEnumerable<Control>
    {
        private readonly List<Control> children = [];

        public int Count => children.Count;
        public Control this[int index] => children[index];

        public void Add(Control child)
        {
            child.Parent = owner;
            children.Add(child);
            owner.ChildAdded(child);
        }

        public void AddRange(Control[] added)
        {
            foreach (Control child in added) Add(child);
        }

        public void Clear()
        {
            foreach (Control child in children)
            {
                owner.ChildRemoved(child);
                child.Parent = null;
            }
            children.Clear();
        }

        internal void Forget(Control child) => children.Remove(child);

        public IEnumerator<Control> GetEnumerator() => children.GetEnumerator();
        IEnumerator IEnumerable.GetEnumerator() => GetEnumerator();
    }
}

/// <summary>Lets a window tell the screen reader something without moving focus.</summary>
public sealed class AccessibleObject(Control owner)
{
    public bool RaiseAutomationNotification(AutomationNotificationKind kind, AutomationNotificationProcessing processing, string text)
    {
        Announce(owner.Inner, text);
        return true;
    }

    /// <summary>ATK's announcement signal, which reaches AT-SPI as object:announcement.</summary>
    internal static void Announce(Gtk.Widget widget, string text)
    {
        if (text != "") GLib.Signal.Emit(widget.Accessible, "announcement", text);
    }
}

/// <summary>Windows marks a shortcut letter with &amp;, GTK with an underscore.</summary>
internal static class Mnemonic
{
    public static bool Has(string text) => text.Replace("&&", "").Contains('&');

    public static string ToGtk(string text) =>
        text.Replace("_", "__").Replace("&&", "\u0001").Replace("&", "_").Replace("\u0001", "&");

    public static string Strip(string text) =>
        text.Replace("&&", "\u0001").Replace("&", "").Replace("\u0001", "&");
}
