using System.Runtime.InteropServices;

namespace System.Windows.Forms;

public abstract class ToolStripItem
{
    public virtual string Text { get; set; } = "";
}

/// <summary>The status bar's text.  Changing it is silent, as on Windows.</summary>
public sealed class ToolStripStatusLabel : ToolStripItem
{
    internal Gtk.Label Label { get; } = new("") { Xalign = 0, Ellipsize = Pango.EllipsizeMode.End };

    public bool Spring { get; set; }
    public Drawing.ContentAlignment TextAlign { get; set; }

    public override string Text
    {
        get => Label.Text;
        set => Label.Text = value;
    }
}

public sealed class ToolStripMenuItem : ToolStripItem
{
    private readonly Gtk.MenuItem item;

    public ToolStripMenuItem(string text) : this(text, null, null) { }

    public ToolStripMenuItem(string text, object? image, EventHandler? onClick)
    {
        Text = text;
        item = new Gtk.MenuItem(Mnemonic.ToGtk(text));
        DropDownItems = new ToolStripItemCollection(this);
        if (onClick != null) item.Activated += (_, _) => Later.Run(() => onClick(this, EventArgs.Empty));
    }

    internal Gtk.MenuItem Item => item;
    public ToolStripItemCollection DropDownItems { get; }

    public bool Enabled
    {
        get => item.Sensitive;
        set => item.Sensitive = value;
    }

    public event EventHandler? DropDownOpening;

    public sealed class ToolStripItemCollection(ToolStripMenuItem owner)
    {
        private Gtk.Menu? menu;

        public void Add(string text, object? image, EventHandler onClick) => Add(new ToolStripMenuItem(text, image, onClick));

        public void Add(ToolStripMenuItem added)
        {
            if (menu == null)
            {
                menu = new Gtk.Menu();
                menu.Shown += (_, _) => owner.DropDownOpening?.Invoke(owner, EventArgs.Empty);
                owner.item.Submenu = menu;
            }
            menu.Append(added.item);
            added.item.Show();
        }
    }
}

public sealed class StatusStrip : Control
{
    private readonly Gtk.Box row;

    public StatusStrip() : this(new Gtk.Box(Gtk.Orientation.Horizontal, 0)) { }

    private StatusStrip(Gtk.Box row) : base(row)
    {
        this.row = row;
        row.Accessible.Role = Atk.Role.Statusbar;
        Dock = DockStyle.Bottom;
        Items = new ItemCollection(this);
    }

    public bool SizingGrip { get; set; }
    public ItemCollection Items { get; }

    public sealed class ItemCollection(StatusStrip owner)
    {
        public void Add(ToolStripStatusLabel label)
        {
            owner.row.PackStart(label.Label, true, true, 0);
            label.Label.Show();
        }
    }
}

public sealed class MenuStrip : Control
{
    private readonly Gtk.MenuBar bar;

    public MenuStrip() : this(new Gtk.MenuBar()) { }

    private MenuStrip(Gtk.MenuBar bar) : base(bar)
    {
        this.bar = bar;
        Dock = DockStyle.Top;
        Items = new ItemCollection(this);
    }

    public ItemCollection Items { get; }

    public sealed class ItemCollection(MenuStrip owner)
    {
        public void Add(ToolStripMenuItem item)
        {
            owner.bar.Append(item.Item);
            item.Item.Show();
        }
    }
}

/// <summary>
/// GTK highlights the menu bar on F10 and offers no call that does the same, so letting go of
/// Alt is turned into that key.
/// </summary>
internal static class MenuKey
{
    private const int KeyPress = 8;
    private const int F10 = 0xffc7;

    // GdkEventKey, up to the key
    [StructLayout(LayoutKind.Sequential)]
    private struct EventKey
    {
        public int Type;
        public IntPtr Window;
        public sbyte SendEvent;
        public uint Time;
        public uint State;
        public uint KeyValue;
    }

    public static void Press(Gtk.Window window, Gdk.EventKey released)
    {
        IntPtr copy = gdk_event_copy(released.Handle);
        try
        {
            var key = Marshal.PtrToStructure<EventKey>(copy);
            key.Type = KeyPress;
            key.State = 0;
            key.KeyValue = F10;
            Marshal.StructureToPtr(key, copy, false);
            gtk_widget_event(window.Handle, copy);
        }
        finally
        {
            gdk_event_free(copy);
        }
    }

    [DllImport("libgdk-3.so.0")]
    private static extern IntPtr gdk_event_copy(IntPtr source);

    [DllImport("libgdk-3.so.0")]
    private static extern void gdk_event_free(IntPtr copy);

    [DllImport("libgtk-3.so.0")]
    private static extern bool gtk_widget_event(IntPtr widget, IntPtr send);
}
