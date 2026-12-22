using System.Drawing;

namespace System.Windows.Forms;

/// <summary>
/// A container that docks its children the way Windows does: the last one added goes to the
/// edge first, and a filling child gets what is left.  Tab follows the order they were added.
/// </summary>
public abstract class DockingControl : Control
{
    private readonly Gtk.Box holder;

    private protected DockingControl(Gtk.Widget outer, Gtk.Box holder) : base(outer) => this.holder = holder;

    private protected Gtk.Box Holder => holder;

    internal override void ChildAdded(Control child)
    {
        foreach (Gtk.Widget widget in holder.Children) holder.Remove(widget);
        foreach (Control docked in Controls.Reverse())
        {
            if (docked.Dock == DockStyle.Bottom) holder.PackEnd(docked.Outer, false, false, 2);
            else if (docked.Dock is DockStyle.Top) holder.PackStart(docked.Outer, false, false, 2);
        }
        foreach (Control filling in Controls.Where(control => control.Dock is DockStyle.Fill or DockStyle.None))
        {
            holder.PackStart(filling.Outer, true, true, 2);
        }
        holder.FocusChain = Controls.Select(control => control.Outer).ToArray();
        LabelLinks.Connect(Controls);
    }
}

public abstract class UserControl : DockingControl
{
    private readonly Gtk.ScrolledWindow scroller;

    protected UserControl() : this(new Gtk.ScrolledWindow { CanFocus = false }, new Gtk.Box(Gtk.Orientation.Vertical, 0)) { }

    private UserControl(Gtk.ScrolledWindow scroller, Gtk.Box holder) : base(Fill(scroller, holder), holder) => this.scroller = scroller;

    private static Gtk.ScrolledWindow Fill(Gtk.ScrolledWindow scroller, Gtk.Box holder)
    {
        var port = new Gtk.Viewport { ShadowType = Gtk.ShadowType.None };
        port.Add(holder);
        // the control with the focus is scrolled into view
        holder.FocusVadjustment = scroller.Vadjustment;
        holder.FocusHadjustment = scroller.Hadjustment;
        scroller.Add(port);
        return scroller;
    }

    public bool AutoScroll { get; set; }
}

public sealed class FlowLayoutPanel : Control
{
    private readonly Gtk.Box row;

    public FlowLayoutPanel() : this(new Gtk.Box(Gtk.Orientation.Horizontal, 6)) { }

    private FlowLayoutPanel(Gtk.Box row) : base(row) => this.row = row;

    public FlowDirection FlowDirection { get; set; }
    public bool WrapContents { get; set; }

    internal override void ChildAdded(Control child)
    {
        row.PackStart(child.Outer, false, false, 0);
        LabelLinks.Connect(Controls);
    }
}

public sealed class TableLayoutPanel : Control
{
    private readonly Gtk.Grid grid;

    public TableLayoutPanel() : this(new Gtk.Grid { RowSpacing = 6, ColumnSpacing = 6 }) { }

    private TableLayoutPanel(Gtk.Grid grid) : base(grid) => this.grid = grid;

    public int ColumnCount { get; set; } = 1;
    public int RowCount { get; set; }
    public List<RowStyle> RowStyles { get; } = [];
    public List<ColumnStyle> ColumnStyles { get; } = [];

    internal override void ChildAdded(Control child)
    {
        int index = Controls.Count - 1;
        int row = index / ColumnCount;
        bool stretches = row < RowStyles.Count && RowStyles[row].SizeType == SizeType.Percent;
        child.Outer.Vexpand = stretches;
        child.Outer.Hexpand = ColumnCount == 1;
        grid.Attach(child.Outer, index % ColumnCount, row, 1, 1);
        LabelLinks.Connect(Controls);
    }
}

public sealed class TabPage : DockingControl
{
    public TabPage(string text) : this(text, new Gtk.Box(Gtk.Orientation.Vertical, 0)) { }

    private TabPage(string text, Gtk.Box holder) : base(holder, holder)
    {
        Text = text;
        AccessibleName = text;
    }
}

public sealed class TabControl : Control
{
    private readonly Gtk.Notebook notebook;
    private bool addingPage;

    public TabControl() : this(new Gtk.Notebook()) { }

    private TabControl(Gtk.Notebook notebook) : base(notebook)
    {
        this.notebook = notebook;
        TabPages = new TabPageCollection(this);
        // GTK says so before the page has changed
        notebook.AfterSwitchPage(() => { if (!addingPage && !IsDisposed) SelectedIndexChanged?.Invoke(this, EventArgs.Empty); });
    }

    public TabPageCollection TabPages { get; }
    public TabPage? SelectedTab => notebook.CurrentPage >= 0 && notebook.CurrentPage < Controls.Count ? (TabPage)Controls[notebook.CurrentPage] : null;

    public event EventHandler? SelectedIndexChanged;

    internal override void ChildAdded(Control child)
    {
        addingPage = true;
        notebook.AppendPage(child.Outer, new Gtk.Label(child.Text));
        child.Outer.Show();
        addingPage = false;
    }

    /// <summary>Ctrl+Tab and Ctrl+Shift+Tab, from anywhere in the page.</summary>
    internal void Step(int by)
    {
        if (Controls.Count > 0) notebook.CurrentPage = (notebook.CurrentPage + by + Controls.Count) % Controls.Count;
    }

    public sealed class TabPageCollection(TabControl owner)
    {
        public void Add(TabPage page) => owner.Controls.Add(page);
        public int Count => owner.Controls.Count;
    }
}

internal static class NotebookSignals
{
    public static void AfterSwitchPage(this Gtk.Notebook notebook, Action action) =>
        notebook.AddSignalHandler("switch-page", new EventHandler<Gtk.SwitchPageArgs>((_, _) => action()), typeof(Gtk.SwitchPageArgs));
}

/// <summary>
/// A label with a shortcut letter gives it to the next control, as on Windows.  A drop-down
/// list always gets its label, which is its name to a screen reader.
/// </summary>
internal static class LabelLinks
{
    public static void Connect(Control.ControlCollection controls)
    {
        for (int index = 0; index + 1 < controls.Count; index++)
        {
            if (controls[index] is Label label && (label.HasMnemonic || controls[index + 1] is ComboBox)) label.PointAt(controls[index + 1]);
        }
    }
}
