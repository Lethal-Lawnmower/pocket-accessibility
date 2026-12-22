using System.Drawing;
using System.Windows.Forms.Automation;

namespace System.Windows.Forms;

public sealed class Label : Control
{
    private readonly Gtk.Label label;
    private string text = "";

    public Label() : this(new Gtk.Label { Xalign = 0, UseUnderline = true }) { }

    private Label(Gtk.Label label) : base(label) => this.label = label;

    public AutomationLiveSetting LiveSetting { get; set; }

    public override string Text
    {
        get => text;
        set
        {
            if (text == value) return;
            text = value;
            label.TextWithMnemonic = Mnemonic.ToGtk(value);
            if (MaximumSize.Width > 0)
            {
                label.Wrap = true;
                label.MaxWidthChars = MaximumSize.Width / 8;
            }
            RaiseTextChanged();
            if (LiveSetting != AutomationLiveSetting.Off && IsHandleCreated) AccessibleObject.Announce(label, Mnemonic.Strip(value));
        }
    }

    internal bool HasMnemonic => Mnemonic.Has(text);

    /// <summary>As on Windows, the label's letter goes to the control after it.</summary>
    internal void PointAt(Control next) => label.MnemonicWidget = next.Inner;
}

public sealed class Button : Control
{
    private readonly Gtk.Button button;
    private string text = "";

    public Button() : this(new Gtk.Button { UseUnderline = true, Halign = Gtk.Align.Start }) { }

    private Button(Gtk.Button button) : base(button)
    {
        this.button = button;
        button.Clicked += (_, _) => Later.Run(() =>
        {
            if (IsDisposed) return;
            RaiseClick();
            if (DialogResult != DialogResult.None) FindForm()?.EndDialog(DialogResult);
        });
    }

    public DialogResult DialogResult { get; set; }

    public override string Text
    {
        get => text;
        set
        {
            if (text == value) return;
            text = value;
            button.Label = Mnemonic.ToGtk(value);
        }
    }

    public void PerformClick()
    {
        if (Enabled && Visible) button.Click();
    }
}

public sealed class CheckBox : Control
{
    private readonly Gtk.CheckButton check;
    private string text = "";

    public CheckBox() : this(new Gtk.CheckButton { UseUnderline = true, Halign = Gtk.Align.Start }) { }

    private CheckBox(Gtk.CheckButton check) : base(check)
    {
        this.check = check;
        check.Toggled += (_, _) => CheckedChanged?.Invoke(this, EventArgs.Empty);
    }

    public event EventHandler? CheckedChanged;

    public bool Checked
    {
        get => check.Active;
        set => check.Active = value;
    }

    public override string Text
    {
        get => text;
        set
        {
            if (text == value) return;
            text = value;
            check.Label = Mnemonic.ToGtk(value);
            check.UseUnderline = true;
        }
    }
}

/// <summary>One line, or with Multiline a wrapped text the arrow keys read line by line.</summary>
public sealed class TextBox : Control
{
    // Which widget it is depends on Multiline, set after construction, so both exist and one is shown.
    private readonly Gtk.Entry entry;
    private readonly Gtk.TextView view;
    private readonly Gtk.ScrolledWindow scroller;
    private bool multiline, readOnly;

    public TextBox() : this(new Gtk.Box(Gtk.Orientation.Vertical, 0), new Gtk.Entry()) { }

    private TextBox(Gtk.Box holder, Gtk.Entry entry) : base(holder)
    {
        this.entry = entry;
        view = new Gtk.TextView { WrapMode = Gtk.WrapMode.WordChar, AcceptsTab = false, LeftMargin = 4, RightMargin = 4 };
        scroller = new Gtk.ScrolledWindow { CanFocus = false, ShadowType = Gtk.ShadowType.In };
        scroller.SetPolicy(Gtk.PolicyType.Never, Gtk.PolicyType.Automatic);
        scroller.Add(view);
        holder.PackStart(entry, false, false, 0);
        entry.Show();
        entry.Changed += (_, _) => RaiseTextChanged();
        view.Buffer.Changed += (_, _) => RaiseTextChanged();
        entry.FocusOutEvent += (_, _) => RaiseLeaveIfFocusMoved();
        view.FocusOutEvent += (_, _) => RaiseLeaveIfFocusMoved();
    }

    internal override Gtk.Widget Inner => multiline ? view : entry;

    public bool Multiline
    {
        get => multiline;
        set
        {
            if (multiline == value) return;
            multiline = value;
            var holder = (Gtk.Box)Outer;
            holder.Remove(value ? entry : scroller);
            holder.PackStart(value ? scroller : entry, value, value, 0);
            if (value) scroller.ShowAll();
            else entry.Show();
            ApplyAccessibleName();
        }
    }

    public ScrollBars ScrollBars { get; set; }

    public bool ReadOnly
    {
        get => readOnly;
        set
        {
            readOnly = value;
            entry.IsEditable = !value;
            view.Editable = !value;
        }
    }

    public override string Text
    {
        get => multiline ? view.Buffer.Text : entry.Text;
        set
        {
            string shown = value.ReplaceLineEndings("\n");
            if (Text == shown) return;
            if (multiline)
            {
                view.Buffer.Text = shown;
                view.Buffer.PlaceCursor(view.Buffer.StartIter);
            }
            else
            {
                entry.Text = shown;
            }
        }
    }

    public void Clear() => Text = "";

    /// <summary>Only used to put the cursor at the start.</summary>
    public void Select(int start, int length)
    {
        if (multiline) view.Buffer.PlaceCursor(view.Buffer.GetIterAtOffset(start));
        else entry.SelectRegion(start, start + length);
    }
}

public sealed class ProgressBar : Control
{
    private readonly Gtk.ProgressBar bar;
    private ProgressBarStyle style;
    private int value;

    public ProgressBar() : this(new Gtk.ProgressBar()) { }

    private ProgressBar(Gtk.ProgressBar bar) : base(bar) => this.bar = bar;

    public int Minimum { get; set; }
    public int Maximum { get; set; } = 100;

    public int Value
    {
        get => value;
        set
        {
            this.value = value;
            if (style == ProgressBarStyle.Blocks) bar.Fraction = (double)(value - Minimum) / (Maximum - Minimum);
        }
    }

    public ProgressBarStyle Style
    {
        get => style;
        set
        {
            if (style == value) return;
            style = value;
            if (value == ProgressBarStyle.Marquee)
            {
                GLib.Timeout.Add(150, () =>
                {
                    if (IsDisposed || style != ProgressBarStyle.Marquee) return false;
                    bar.Pulse();
                    return true;
                });
            }
            else
            {
                Value = this.value;
            }
        }
    }
}
