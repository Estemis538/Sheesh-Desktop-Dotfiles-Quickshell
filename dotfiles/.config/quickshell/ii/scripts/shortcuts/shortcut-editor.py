#!/usr/bin/env python3
"""
Desktop Shortcut Editor
A GTK3 native window for creating and editing desktop shortcuts
for the Quickshell ii configuration.

Usage:
  shortcut-editor.py                        # Create new shortcut
  shortcut-editor.py --index <n>            # Edit shortcut at index n
  shortcut-editor.py --index <n> --delete   # Delete shortcut at index n
"""

import gi
gi.require_version('Gtk', '3.0')
from gi.repository import Gtk, Gdk, GLib
import json
import os
import sys
import argparse

SHORTCUTS_FILE = os.path.expanduser("~/.local/state/quickshell/user/desktop_shortcuts.json")

CSS = b"""
window {
    background-color: #1e2030;
    color: #cdd6f4;
}
.title {
    font-size: 18px;
    font-weight: bold;
    color: #cdd6f4;
    margin-bottom: 8px;
}
.label-field {
    font-size: 13px;
    color: #a6adc8;
    margin-top: 8px;
}
entry {
    background-color: #313244;
    color: #cdd6f4;
    border: 1px solid #45475a;
    border-radius: 6px;
    padding: 8px 10px;
    font-size: 13px;
    caret-color: #cba6f7;
}
entry:focus {
    border-color: #cba6f7;
    box-shadow: 0 0 0 2px rgba(203, 166, 247, 0.2);
}
.btn-cancel {
    background-color: #313244;
    color: #cdd6f4;
    border: 1px solid #45475a;
    border-radius: 20px;
    padding: 8px 20px;
    font-size: 13px;
    min-width: 90px;
}
.btn-cancel:hover {
    background-color: #45475a;
}
.btn-save {
    background-color: #cba6f7;
    color: #1e1e2e;
    border: none;
    border-radius: 20px;
    padding: 8px 20px;
    font-size: 13px;
    font-weight: bold;
    min-width: 90px;
}
.btn-save:hover {
    background-color: #b4befe;
}
.btn-delete {
    background-color: #f38ba8;
    color: #1e1e2e;
    border: none;
    border-radius: 20px;
    padding: 8px 20px;
    font-size: 13px;
    font-weight: bold;
}
.btn-delete:hover {
    background-color: #eba0ac;
}
.separator {
    background-color: #313244;
    margin: 8px 0;
}
check {
    color: #cdd6f4;
}
check:checked {
    color: #cba6f7;
}
.preview-box {
    background-color: #181825;
    border-radius: 10px;
    border: 1px solid #313244;
    padding: 12px;
    margin-top: 4px;
}
.preview-name {
    font-size: 12px;
    color: #cdd6f4;
}
.icon-hint {
    font-size: 11px;
    color: #6c7086;
    font-style: italic;
}
"""

COMMON_ICONS = [
    ("terminal", "Terminal"),
    ("public", "Браузер"),
    ("folder", "Папка"),
    ("settings", "Настройки"),
    ("code", "Редактор кода"),
    ("music_note", "Музыка"),
    ("videocam", "Видео"),
    ("image", "Изображения"),
    ("calculate", "Калькулятор"),
    ("mail", "Почта"),
    ("chat", "Мессенджер"),
    ("games", "Игры"),
    ("download", "Загрузки"),
    ("search", "Поиск"),
    ("person", "Профиль"),
]


def load_shortcuts():
    if not os.path.exists(SHORTCUTS_FILE):
        return {"gridSize": 1, "shortcuts": []}
    try:
        with open(SHORTCUTS_FILE, "r") as f:
            return json.load(f)
    except Exception:
        return {"gridSize": 1, "shortcuts": []}


def save_shortcuts(data):
    os.makedirs(os.path.dirname(SHORTCUTS_FILE), exist_ok=True)
    with open(SHORTCUTS_FILE, "w") as f:
        json.dump(data, f, ensure_ascii=False, indent=2)


class ShortcutEditorWindow(Gtk.Window):
    def __init__(self, edit_index=None):
        super().__init__(title="Ярлык рабочего стола")
        self.edit_index = edit_index
        self.data = load_shortcuts()

        # Apply CSS
        css_provider = Gtk.CssProvider()
        css_provider.load_from_data(CSS)
        Gtk.StyleContext.add_provider_for_screen(
            Gdk.Screen.get_default(),
            css_provider,
            Gtk.STYLE_PROVIDER_PRIORITY_APPLICATION
        )

        self.set_default_size(420, -1)
        self.set_resizable(False)
        self.set_position(Gtk.WindowPosition.CENTER)
        self.set_border_width(24)
        self.set_keep_above(True)

        # Close on Escape
        self.connect("key-press-event", self._on_key_press)

        # Main vertical box
        vbox = Gtk.Box(orientation=Gtk.Orientation.VERTICAL, spacing=6)
        self.add(vbox)

        # Title
        title_text = "Изменить ярлык" if edit_index is not None else "Создать ярлык / папку"
        title = Gtk.Label(label=title_text)
        title.get_style_context().add_class("title")
        title.set_halign(Gtk.Align.START)
        vbox.pack_start(title, False, False, 0)

        sep = Gtk.Separator()
        sep.get_style_context().add_class("separator")
        vbox.pack_start(sep, False, False, 4)

        # Name field
        lbl_name = Gtk.Label(label="Название ярлыка")
        lbl_name.get_style_context().add_class("label-field")
        lbl_name.set_halign(Gtk.Align.START)
        vbox.pack_start(lbl_name, False, False, 0)

        self.entry_name = Gtk.Entry()
        self.entry_name.set_placeholder_text("Например: Firefox, Музыка, Проекты...")
        vbox.pack_start(self.entry_name, False, False, 2)

        # Icon field
        lbl_icon = Gtk.Label(label="Иконка (имя из Material Symbols)")
        lbl_icon.get_style_context().add_class("label-field")
        lbl_icon.set_halign(Gtk.Align.START)
        vbox.pack_start(lbl_icon, False, False, 0)

        self.entry_icon = Gtk.Entry()
        self.entry_icon.set_placeholder_text("terminal, folder, public, music_note...")
        vbox.pack_start(self.entry_icon, False, False, 2)

        # Icon hint
        lbl_hint = Gtk.Label(label="Открой fonts.google.com/icons чтобы найти нужное имя")
        lbl_hint.get_style_context().add_class("icon-hint")
        lbl_hint.set_halign(Gtk.Align.START)
        vbox.pack_start(lbl_hint, False, False, 0)

        # Quick icon picker
        lbl_quick = Gtk.Label(label="Быстрый выбор:")
        lbl_quick.get_style_context().add_class("label-field")
        lbl_quick.set_halign(Gtk.Align.START)
        vbox.pack_start(lbl_quick, False, False, 4)

        icon_flow = Gtk.FlowBox()
        icon_flow.set_max_children_per_line(5)
        icon_flow.set_selection_mode(Gtk.SelectionMode.NONE)
        icon_flow.set_homogeneous(True)
        icon_flow.set_column_spacing(4)
        icon_flow.set_row_spacing(4)

        for icon_name, icon_label in COMMON_ICONS:
            btn = Gtk.Button(label=icon_label)
            btn.set_tooltip_text(icon_name)
            btn.connect("clicked", lambda b, n=icon_name: self.entry_icon.set_text(n))
            icon_flow.add(btn)

        vbox.pack_start(icon_flow, False, False, 0)

        # Command / Path field
        self.lbl_cmd = Gtk.Label(label="Команда для запуска")
        self.lbl_cmd.get_style_context().add_class("label-field")
        self.lbl_cmd.set_halign(Gtk.Align.START)
        vbox.pack_start(self.lbl_cmd, False, False, 0)

        cmd_box = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=6)
        self.entry_cmd = Gtk.Entry()
        self.entry_cmd.set_placeholder_text("kitty, firefox, dolphin /home/user/Проекты...")
        cmd_box.pack_start(self.entry_cmd, True, True, 0)

        # Browse button for folders
        btn_browse = Gtk.Button(label="📂")
        btn_browse.set_tooltip_text("Выбрать папку")
        btn_browse.connect("clicked", self._browse_folder)
        cmd_box.pack_start(btn_browse, False, False, 0)

        vbox.pack_start(cmd_box, False, False, 2)

        # Is folder checkbox
        self.check_folder = Gtk.CheckButton(label="  Это папка (открывать файловым менеджером)")
        self.check_folder.connect("toggled", self._on_folder_toggled)
        vbox.pack_start(self.check_folder, False, False, 8)

        sep2 = Gtk.Separator()
        sep2.get_style_context().add_class("separator")
        vbox.pack_start(sep2, False, False, 4)

        # Buttons row
        btn_box = Gtk.Box(orientation=Gtk.Orientation.HORIZONTAL, spacing=8)
        btn_box.set_halign(Gtk.Align.END)

        if edit_index is not None:
            btn_delete = Gtk.Button(label="Удалить")
            btn_delete.get_style_context().add_class("btn-delete")
            btn_delete.connect("clicked", self._on_delete)
            btn_box.pack_start(btn_delete, False, False, 0)

            # Spacer
            btn_box.pack_start(Gtk.Box(), True, True, 0)

        btn_cancel = Gtk.Button(label="Отмена")
        btn_cancel.get_style_context().add_class("btn-cancel")
        btn_cancel.connect("clicked", lambda _: self.destroy())
        btn_box.pack_start(btn_cancel, False, False, 0)

        btn_save = Gtk.Button(label="Сохранить")
        btn_save.get_style_context().add_class("btn-save")
        btn_save.connect("clicked", self._on_save)
        btn_box.pack_start(btn_save, False, False, 0)

        vbox.pack_start(btn_box, False, False, 0)

        # Pre-fill if editing
        if edit_index is not None and edit_index < len(self.data["shortcuts"]):
            sc = self.data["shortcuts"][edit_index]
            self.entry_name.set_text(sc.get("name", ""))
            self.entry_icon.set_text(sc.get("icon", ""))
            self.entry_cmd.set_text(sc.get("command", ""))
            self.check_folder.set_active(sc.get("isFolder", False))
        else:
            self.entry_name.set_text("")
            self.entry_icon.set_text("terminal")
            self.entry_cmd.set_text("")

        self.show_all()

    def _on_folder_toggled(self, btn):
        if btn.get_active():
            self.lbl_cmd.set_text("Путь к папке")
            self.entry_cmd.set_placeholder_text("/home/user/Документы...")
        else:
            self.lbl_cmd.set_text("Команда для запуска")
            self.entry_cmd.set_placeholder_text("kitty, firefox, dolphin...")

    def _browse_folder(self, btn):
        dialog = Gtk.FileChooserDialog(
            title="Выбрать папку",
            parent=self,
            action=Gtk.FileChooserAction.SELECT_FOLDER,
        )
        dialog.add_buttons(
            Gtk.STOCK_CANCEL, Gtk.ResponseType.CANCEL,
            "Выбрать", Gtk.ResponseType.OK,
        )
        if dialog.run() == Gtk.ResponseType.OK:
            path = dialog.get_filename()
            self.entry_cmd.set_text(path)
            self.check_folder.set_active(True)
            if not self.entry_icon.get_text():
                self.entry_icon.set_text("folder")
        dialog.destroy()

    def _on_save(self, btn):
        name = self.entry_name.get_text().strip()
        icon = self.entry_icon.get_text().strip() or "terminal"
        cmd = self.entry_cmd.get_text().strip()
        is_folder = self.check_folder.get_active()

        if not name:
            self._shake(self.entry_name)
            return
        if not cmd:
            self._shake(self.entry_cmd)
            return

        shortcut = {
            "id": f"shortcut_{int(GLib.get_real_time())}",
            "name": name,
            "icon": icon,
            "isFolder": is_folder,
            "command": cmd,
        }

        if self.edit_index is not None and self.edit_index < len(self.data["shortcuts"]):
            shortcut["id"] = self.data["shortcuts"][self.edit_index]["id"]
            self.data["shortcuts"][self.edit_index] = shortcut
        else:
            self.data["shortcuts"].append(shortcut)

        save_shortcuts(self.data)
        self.destroy()

    def _on_delete(self, btn):
        confirm = Gtk.MessageDialog(
            parent=self,
            flags=Gtk.DialogFlags.MODAL,
            message_type=Gtk.MessageType.QUESTION,
            buttons=Gtk.ButtonsType.YES_NO,
            text="Удалить ярлык?",
        )
        confirm.format_secondary_text("Ярлык будет удалён с рабочего стола. Само приложение не удаляется.")
        if confirm.run() == Gtk.ResponseType.YES:
            del self.data["shortcuts"][self.edit_index]
            save_shortcuts(self.data)
            confirm.destroy()
            self.destroy()
        else:
            confirm.destroy()

    def _shake(self, widget):
        """Visual feedback for empty required fields"""
        ctx = widget.get_style_context()
        ctx.add_class("error")
        def remove_error():
            ctx.remove_class("error")
            return False
        GLib.timeout_add(1000, remove_error)

    def _on_key_press(self, widget, event):
        if event.keyval == Gdk.KEY_Escape:
            self.destroy()
        elif event.keyval == Gdk.KEY_Return and (event.state & Gdk.ModifierType.CONTROL_MASK):
            self._on_save(None)


def main():
    parser = argparse.ArgumentParser(description="Desktop Shortcut Editor")
    parser.add_argument("--index", type=int, default=None, help="Index of shortcut to edit")
    args = parser.parse_args()

    win = ShortcutEditorWindow(edit_index=args.index)
    win.connect("destroy", Gtk.main_quit)
    Gtk.main()


if __name__ == "__main__":
    main()
