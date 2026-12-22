using System.Drawing;

namespace System.Windows.Forms;

/// <summary>GTK's own message window, which screen readers read when it opens.</summary>
public static class MessageBox
{
    public static DialogResult Show(IWin32Window? owner, string text, string caption, MessageBoxButtons buttons,
        MessageBoxIcon icon, MessageBoxDefaultButton defaultButton = MessageBoxDefaultButton.Button1)
    {
        (string Label, DialogResult Result)[] choices = buttons switch
        {
            MessageBoxButtons.OKCancel => [("OK", DialogResult.OK), ("Cancel", DialogResult.Cancel)],
            MessageBoxButtons.YesNo => [("&Yes", DialogResult.Yes), ("&No", DialogResult.No)],
            MessageBoxButtons.YesNoCancel => [("&Yes", DialogResult.Yes), ("&No", DialogResult.No), ("Cancel", DialogResult.Cancel)],
            _ => [("OK", DialogResult.OK)],
        };
        int chosen = Dialogs.Ask(owner, caption, text, null, icon, choices.Select(choice => choice.Label), (int)defaultButton);
        // Escape or closing the window: the answer that changes nothing
        return chosen >= 0 ? choices[chosen].Result : choices[^1].Result;
    }
}

public sealed class TaskDialogButton(string text)
{
    public string Text => text;
}

public sealed class TaskDialogPage
{
    public string Caption { get; set; } = "";
    public string Heading { get; set; } = "";
    public string Text { get; set; } = "";
    public List<TaskDialogButton> Buttons { get; } = [];
    public TaskDialogButton? DefaultButton { get; set; }
}

public static class TaskDialog
{
    public static TaskDialogButton ShowDialog(IWin32Window owner, TaskDialogPage page)
    {
        int chosen = Dialogs.Ask(owner, page.Caption, page.Heading, page.Text, MessageBoxIcon.None,
            page.Buttons.Select(button => button.Text), Math.Max(0, page.Buttons.IndexOf(page.DefaultButton!)));
        return page.Buttons[chosen >= 0 ? chosen : page.Buttons.Count - 1];
    }
}

internal static class Dialogs
{
    /// <returns>The chosen button's index, or -1 when the window was closed.</returns>
    public static int Ask(IWin32Window? owner, string caption, string text, string? more, MessageBoxIcon icon,
        IEnumerable<string> labels, int defaultButton)
    {
        Gtk.MessageType type = icon switch
        {
            MessageBoxIcon.Error => Gtk.MessageType.Error,
            MessageBoxIcon.Question => Gtk.MessageType.Question,
            MessageBoxIcon.Warning => Gtk.MessageType.Warning,
            MessageBoxIcon.Information => Gtk.MessageType.Info,
            _ => Gtk.MessageType.Other,
        };
        var dialog = new Gtk.MessageDialog(Form.OwnerWindow(owner), Gtk.DialogFlags.Modal, type, Gtk.ButtonsType.None, false, "%s", "")
        {
            Title = caption,
            Text = text,
            SecondaryText = more ?? "",
        };
        dialog.Accessible.Name = caption; // GTK would say only "Information" or "Error"
        int count = 0;
        foreach (string label in labels) dialog.AddButton(Mnemonic.ToGtk(label), count++).SetProperty("use-underline", new GLib.Value(true));
        dialog.DefaultResponse = (Gtk.ResponseType)defaultButton;
        (dialog.GetWidgetForResponse(defaultButton) as Gtk.Widget)?.GrabFocus();
        int answer = dialog.Run();
        dialog.Destroy();
        return answer >= 0 ? answer : -1;
    }

    public static string? ChooseFile(IWin32Window? owner, string title, Gtk.FileChooserAction action, string filters)
    {
        var chooser = new Gtk.FileChooserDialog(title, Form.OwnerWindow(owner), action);
        chooser.AddButton("_Cancel", Gtk.ResponseType.Cancel);
        chooser.AddButton("_Open", Gtk.ResponseType.Accept);
        chooser.DefaultResponse = Gtk.ResponseType.Accept;
        string[] parts = filters.Split('|');
        for (int index = 0; index + 1 < parts.Length; index += 2)
        {
            var filter = new Gtk.FileFilter { Name = parts[index] };
            foreach (string pattern in parts[index + 1].Split(';')) filter.AddPattern(pattern == "*.*" ? "*" : AnyCase(pattern));
            chooser.AddFilter(filter);
        }
        string? chosen = chooser.Run() == (int)Gtk.ResponseType.Accept ? chooser.Filename : null;
        chooser.Destroy();
        return chosen;
    }

    /// <summary>File names have a case on Linux: a filter for .gb must show .GB too.</summary>
    private static string AnyCase(string pattern) =>
        string.Concat(pattern.Select(c => char.IsAsciiLetter(c) ? $"[{char.ToLowerInvariant(c)}{char.ToUpperInvariant(c)}]" : c.ToString()));
}

public sealed class OpenFileDialog : IDisposable
{
    public string Title { get; set; } = "";
    public string Filter { get; set; } = "";
    public string FileName { get; private set; } = "";

    public DialogResult ShowDialog(IWin32Window owner)
    {
        if (Dialogs.ChooseFile(owner, Title, Gtk.FileChooserAction.Open, Filter) is not string chosen) return DialogResult.Cancel;
        FileName = chosen;
        return DialogResult.OK;
    }

    public void Dispose() { }
}

public sealed class FolderBrowserDialog : IDisposable
{
    public string Description { get; set; } = "";
    public bool UseDescriptionForTitle { get; set; }
    public string SelectedPath { get; private set; } = "";

    public DialogResult ShowDialog(IWin32Window owner)
    {
        if (Dialogs.ChooseFile(owner, Description, Gtk.FileChooserAction.SelectFolder, "") is not string chosen) return DialogResult.Cancel;
        SelectedPath = chosen;
        return DialogResult.OK;
    }

    public void Dispose() { }
}
