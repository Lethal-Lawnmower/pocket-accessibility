// The Windows Forms names our programs use for choices and small values.
namespace System.Drawing
{
    public enum ContentAlignment { MiddleLeft }
}

namespace System.Windows.Forms.Automation
{
    public enum AutomationNotificationKind { ActionCompleted }
    public enum AutomationNotificationProcessing { ImportantMostRecent }
    public enum AutomationLiveSetting { Off, Polite, Assertive }
}

namespace System.Windows.Forms
{
    public enum DockStyle { None, Top, Bottom, Fill }
    public enum AutoScaleMode { None, Dpi }
    public enum AutoSizeMode { GrowOnly, GrowAndShrink }
    public enum FormStartPosition { CenterScreen, CenterParent }
    public enum FormWindowState { Normal, Minimized }
    public enum FlowDirection { LeftToRight }
    public enum SizeType { AutoSize, Percent }
    public enum ScrollBars { None, Vertical }
    public enum ComboBoxStyle { DropDownList }
    public enum CheckState { Unchecked, Checked }
    public enum ProgressBarStyle { Blocks, Marquee }
    public enum DialogResult { None, OK, Cancel, Yes, No }
    public enum MessageBoxButtons { OK, OKCancel, YesNo, YesNoCancel }
    public enum MessageBoxIcon { None, Error, Question, Warning, Information }
    public enum MessageBoxDefaultButton { Button1, Button2, Button3 }
    public enum Keys { None, Enter, Escape, Delete, Tab, S, Y, Z }

    public readonly record struct Padding(int Left, int Top, int Right, int Bottom)
    {
        public Padding(int all) : this(all, all, all, all) { }
    }

    public sealed record RowStyle(SizeType SizeType, float Height = 0);
    public sealed record ColumnStyle(SizeType SizeType, float Width = 0);

    public interface IWin32Window;

    public sealed class KeyEventArgs(Keys keyCode, bool control, bool shift, bool alt) : EventArgs
    {
        public Keys KeyCode => keyCode;
        public bool Control => control;
        public bool Shift => shift;
        public bool Alt => alt;
        public bool Handled { get; set; }
        public bool SuppressKeyPress { get; set; }
    }

    public delegate void KeyEventHandler(object? sender, KeyEventArgs e);

    public sealed class ItemCheckEventArgs(int index, CheckState newValue, CheckState currentValue) : EventArgs
    {
        public int Index => index;
        public CheckState NewValue { get; set; } = newValue;
        public CheckState CurrentValue => currentValue;
    }

    public delegate void ItemCheckEventHandler(object? sender, ItemCheckEventArgs e);

    public sealed class FormClosingEventArgs : EventArgs
    {
        public bool Cancel { get; set; }
    }

    public delegate void FormClosingEventHandler(object? sender, FormClosingEventArgs e);
    public delegate void FormClosedEventHandler(object? sender, EventArgs e);
}
