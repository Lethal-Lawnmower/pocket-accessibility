using System.Collections;
using System.Runtime.InteropServices;

namespace System.Windows.Forms;

/// <summary>
/// A list whose items are spoken as list items.  Each row's accessible name is the item's text.
/// The arrow keys, Home, End, Page Up and Page Down and typing a letter move the selection,
/// and the focus goes with it.
/// </summary>
public class ListBox : Control
{
    private readonly Gtk.ScrolledWindow scroller;
    private readonly Gtk.Container rows;
    private protected readonly List<Gtk.Widget> RowWidgets = [];
    private int selectedIndex = -1;
    private bool changingSelection, refilling;

    public ListBox() : this(new Gtk.ScrolledWindow(), NewList()) { }

    private protected ListBox(Gtk.ScrolledWindow scroller, Gtk.Container rows) : base(Pack(scroller, rows), rows)
    {
        this.scroller = scroller;
        this.rows = rows;
        Items = new ObjectCollection(this);
        StandIn(true);
        if (rows is Gtk.ListBox list)
        {
            list.RowSelected += (_, args) =>
            {
                if (changingSelection || args.Row == null) return;
                RowBecameCurrent(args.Row.Index);
                args.Row.GrabFocus();
            };
            list.Focused += LeaveOnTab;
            list.ListRowActivated += (_, _) => RaiseDoubleClick();
        }
    }

    /// <summary>GTK's list would take Tab to its next row.  Unanswered, Tab goes on to the next control.</summary>
    [GLib.ConnectBefore]
    private void LeaveOnTab(object sender, Gtk.FocusedArgs args)
    {
        if (args.Direction is Gtk.DirectionType.TabForward or Gtk.DirectionType.TabBackward && ContainsFocus)
        {
            StopSignal(rows.Handle, "focus");
        }
    }

    [DllImport("libgobject-2.0.so.0", EntryPoint = "g_signal_stop_emission_by_name")]
    private static extern void StopSignal(IntPtr instance, string signal);

    private static Gtk.ListBox NewList() => new() { SelectionMode = Gtk.SelectionMode.Browse, ActivateOnSingleClick = false };

    private static Gtk.ScrolledWindow Pack(Gtk.ScrolledWindow scroller, Gtk.Widget rows)
    {
        scroller.CanFocus = false;
        scroller.ShadowType = Gtk.ShadowType.In;
        scroller.SetPolicy(Gtk.PolicyType.Automatic, Gtk.PolicyType.Automatic);
        scroller.MinContentHeight = 80;
        scroller.Add(rows);
        return scroller;
    }

    public ObjectCollection Items { get; }
    public bool IntegralHeight { get; set; }
    public int ItemHeight => 28;
    public int TopIndex { get; set; }

    public event EventHandler? SelectedIndexChanged;

    public object? SelectedItem => selectedIndex >= 0 ? Items[selectedIndex] : null;

    public int SelectedIndex
    {
        get => selectedIndex;
        set
        {
            if (value < -1 || value >= Items.Count) throw new ArgumentOutOfRangeException(nameof(value));
            if (selectedIndex == value) return;
            bool hadFocus = ContainsFocus || refilling;
            selectedIndex = value;
            MakeReachable(Math.Max(0, value));
            ShowSelection();
            if (hadFocus) Focus();
            SelectedIndexChanged?.Invoke(this, EventArgs.Empty);
        }
    }

    public void BeginUpdate() { }
    public void EndUpdate() { }

    /// <summary>The widget the keyboard is on for a row.</summary>
    private protected virtual Gtk.Widget FocusTarget(int index) => RowWidgets[index];

    private protected virtual void ShowSelection()
    {
        if (rows is not Gtk.ListBox list) return;
        changingSelection = true;
        if (selectedIndex >= 0) list.SelectRow((Gtk.ListBoxRow)RowWidgets[selectedIndex]);
        else list.UnselectAll();
        changingSelection = false;
    }

    /// <summary>The player moved to a row.</summary>
    private protected void RowBecameCurrent(int index)
    {
        if (selectedIndex == index) return;
        selectedIndex = index;
        MakeReachable(index);
        SelectedIndexChanged?.Invoke(this, EventArgs.Empty);
    }

    private protected override void ApplyAccessibleName()
    {
        base.ApplyAccessibleName();
        StandIn(Items.Count == 0);
    }

    /// <summary>
    /// GTK gives an empty list no focus, but Windows does: a screen reader then says which list
    /// it is.  While it is empty, the frame around it stands in for it.
    /// </summary>
    private void StandIn(bool empty)
    {
        scroller.CanFocus = empty;
        scroller.Accessible.Role = empty ? Atk.Role.List : Atk.Role.ScrollPane;
        scroller.Accessible.Name = empty ? AccessibleName ?? "" : "";
    }

    public override bool Focus()
    {
        if (IsDisposed || !Inner.IsSensitive) return false;
        refilling = false;
        StandIn(Items.Count == 0);
        if (Items.Count == 0) scroller.GrabFocus();
        else FocusTarget(Math.Max(0, selectedIndex)).GrabFocus();
        return true;
    }

    private protected virtual Gtk.Widget NewRow(object item, bool isChecked)
    {
        string text = item.ToString() ?? "";
        var row = new Gtk.ListBoxRow { new Gtk.Label(text) { Xalign = 0, MarginStart = 6, MarginEnd = 6, MarginTop = 3, MarginBottom = 3 } };
        row.Accessible.Name = text;
        return row;
    }

    internal void AddRow(object item, bool isChecked)
    {
        Gtk.Widget row = NewRow(item, isChecked);
        StandIn(false);
        row.CanFocus = RowWidgets.Count == 0;
        RowWidgets.Add(row);
        rows.Add(row);
        row.ShowAll();
    }

    private void ClearRows()
    {
        // A list being refilled keeps the focus, as on Windows: the selection takes it again, or
        // the list itself if nothing has by the time the program is done.
        if (ContainsFocus && !refilling)
        {
            refilling = true;
            GLib.Idle.Add(() =>
            {
                if (refilling && !IsDisposed && FindForm()?.FocusedWidget == null) Focus();
                refilling = false;
                return false;
            });
        }
        StandIn(true);
        changingSelection = true;
        selectedIndex = -1;
        foreach (Gtk.Widget row in RowWidgets) row.Destroy();
        RowWidgets.Clear();
        changingSelection = false;
    }

    /// <summary>The first letter typed goes to the next item starting with it, as on Windows.</summary>
    internal bool TypeAhead(char letter)
    {
        for (int step = 1; step <= Items.Count; step++)
        {
            int index = (Math.Max(selectedIndex, -1) + step) % Items.Count;
            if (!(Items[index].ToString() ?? "").StartsWith(letter.ToString(), StringComparison.CurrentCultureIgnoreCase)) continue;
            MoveTo(index);
            return true;
        }
        return false;
    }

    private protected void MoveTo(int index)
    {
        SelectedIndex = index;
        FocusTarget(index).GrabFocus();
    }

    /// <summary>
    /// The list is one tab stop, as on Windows, so only the current row can take the focus.
    /// GTK's own list would stop Tab at every row.
    /// </summary>
    private protected void MakeReachable(int index)
    {
        for (int row = 0; row < RowWidgets.Count; row++) RowWidgets[row].CanFocus = row == index;
    }

    /// <summary>The keys that move in a list; true when used.</summary>
    internal bool HandleKey(Gdk.Key key)
    {
        const int Page = 10;
        if (Items.Count == 0) return false;
        // refilled without a selection while it had the focus: the first key goes to the first row
        int at = scroller.IsFocus ? -1 : Math.Max(0, selectedIndex);
        int? target = key switch
        {
            Gdk.Key.Up or Gdk.Key.KP_Up or Gdk.Key.Left or Gdk.Key.KP_Left => at - 1,
            Gdk.Key.Down or Gdk.Key.KP_Down or Gdk.Key.Right or Gdk.Key.KP_Right => at + 1,
            Gdk.Key.Home or Gdk.Key.KP_Home => 0,
            Gdk.Key.End or Gdk.Key.KP_End => Items.Count - 1,
            Gdk.Key.Page_Up or Gdk.Key.KP_Page_Up => at - Page,
            Gdk.Key.Page_Down or Gdk.Key.KP_Page_Down => at + Page,
            _ => null,
        };
        if (target is not int index) return false;
        MoveTo(Math.Clamp(index, 0, Items.Count - 1));
        return true;
    }

    public sealed class ObjectCollection(ListBox owner) : IEnumerable
    {
        private readonly List<object> items = [];

        public int Count => items.Count;
        public object this[int index] => items[index];

        public void Add(object item) => Add(item, false);

        public void Add(object item, bool isChecked)
        {
            items.Add(item);
            owner.AddRow(item, isChecked);
        }

        public void Clear()
        {
            owner.ClearRows();
            items.Clear();
        }

        public IEnumerator GetEnumerator() => items.GetEnumerator();
    }
}

/// <summary>
/// A list of real check boxes, so a screen reader says "checked" or "not checked".  Moving
/// never changes one; Space does.  The place in the list is each box's description, because
/// screen readers count list items but not check boxes.
/// </summary>
public sealed class CheckedListBox : ListBox
{
    private bool settingCheck;

    public CheckedListBox() : base(new Gtk.ScrolledWindow(), NewHolder()) { }

    private static Gtk.Box NewHolder()
    {
        var holder = new Gtk.Box(Gtk.Orientation.Vertical, 0);
        holder.Accessible.Role = Atk.Role.List;
        return holder;
    }

    public bool CheckOnClick { get; set; }

    public event ItemCheckEventHandler? ItemCheck;

    public bool GetItemChecked(int index) => ((Gtk.CheckButton)RowWidgets[index]).Active;

    public void SetItemChecked(int index, bool value)
    {
        if (GetItemChecked(index) != value) ((Gtk.CheckButton)RowWidgets[index]).Active = value;
    }

    private protected override void ShowSelection() { }

    private protected override Gtk.Widget NewRow(object item, bool isChecked)
    {
        var box = new Gtk.CheckButton { Label = item.ToString() ?? "", Active = isChecked, MarginStart = 6 };
        box.AddEvents((int)Gdk.EventMask.ButtonPressMask);
        box.ButtonPressEvent += [GLib.ConnectBefore] (_, _) => MakeReachable(RowWidgets.IndexOf(box));
        box.FocusInEvent += (_, _) =>
        {
            int index = RowWidgets.IndexOf(box);
            box.Accessible.Description = $"{index + 1} of {RowWidgets.Count}";
            RowBecameCurrent(index);
        };
        box.Toggled += (_, _) => OnToggled(box);
        return box;
    }

    /// <summary>Windows asks before the box changes; GTK tells after, so a refusal changes it back.</summary>
    private void OnToggled(Gtk.CheckButton box)
    {
        if (settingCheck) return;
        CheckState now = box.Active ? CheckState.Checked : CheckState.Unchecked;
        CheckState before = box.Active ? CheckState.Unchecked : CheckState.Checked;
        var args = new ItemCheckEventArgs(RowWidgets.IndexOf(box), now, before);
        ItemCheck?.Invoke(this, args);
        if (args.NewValue == now) return;
        settingCheck = true;
        box.Active = args.NewValue == CheckState.Checked;
        settingCheck = false;
    }
}

/// <summary>A drop-down list.  The arrow keys change it while closed, as on Windows.</summary>
public sealed class ComboBox : Control
{
    private readonly Gtk.ComboBoxText combo;
    private bool filling;

    public ComboBox() : this(new Gtk.ComboBoxText()) { }

    private ComboBox(Gtk.ComboBoxText combo) : base(combo)
    {
        this.combo = combo;
        Items = new ObjectCollection(this);
        combo.Changed += (_, _) => { if (!filling) SelectedIndexChanged?.Invoke(this, EventArgs.Empty); };
        combo.AddNotification("popup-shown", (_, _) =>
        {
            if (combo.PopupShown) return;
            // GTK closes the list before it sets the choice; Windows the other way round
            GLib.Idle.Add(() =>
            {
                if (!IsDisposed) DropDownClosed?.Invoke(this, EventArgs.Empty);
                return false;
            });
        });
    }

    public ComboBoxStyle DropDownStyle { get; set; }

    /// <summary>
    /// GTK names a drop-down list by its choice, and screen readers read that as its value; the
    /// name they say is its label's (LabelLinks).  Another name would hide the choice.
    /// </summary>
    private protected override void ApplyAccessibleName() => combo.Accessible.Description = AccessibleDescription ?? "";

    public ObjectCollection Items { get; }

    public event EventHandler? SelectedIndexChanged;
    public event EventHandler? DropDownClosed;

    public object? SelectedItem => combo.Active >= 0 && combo.Active < Items.Count ? Items[combo.Active] : null;

    public int SelectedIndex
    {
        get => combo.Active;
        set => combo.Active = value;
    }

    public void BeginUpdate() { }
    public void EndUpdate() { }

    public sealed class ObjectCollection(ComboBox owner) : IEnumerable
    {
        private readonly List<object> items = [];

        public int Count => items.Count;
        public object this[int index] => items[index];

        public void AddRange(object[] added)
        {
            foreach (object item in added)
            {
                items.Add(item);
                owner.combo.AppendText(item.ToString() ?? "");
            }
        }

        public void Clear()
        {
            owner.filling = true;
            owner.combo.RemoveAll();
            owner.filling = false;
            items.Clear();
        }

        public IEnumerator GetEnumerator() => items.GetEnumerator();
    }
}
