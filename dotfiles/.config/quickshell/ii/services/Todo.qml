pragma Singleton
pragma ComponentBehavior: Bound

import qs.modules.common
import Quickshell;
import Quickshell.Io;
import QtQuick;

/**
 * Simple to-do list manager.
 * Each item is an object with "content" and "done" properties.
 */
Singleton {
    id: root
    property var filePath: Directories.todoPath
    property var list: []
    
    function addItem(item) {
        list.push(item)
        // Reassign to trigger onListChanged
        root.list = list.slice(0)
        todoFileView.setText(JSON.stringify(root.list))
    }

    function addTask(desc) {
        const item = {
            "content": desc,
            "done": false,
        }
        addItem(item)
    }

    function markDone(index) {
        if (index >= 0 && index < list.length) {
            list[index].done = true
            // Reassign to trigger onListChanged
            root.list = list.slice(0)
            root._persist()
        }
    }

    function markUnfinished(index) {
        if (index >= 0 && index < list.length) {
            list[index].done = false
            // Reassign to trigger onListChanged
            root.list = list.slice(0)
            root._persist()
        }
    }

    function deleteItem(index) {
        if (index >= 0 && index < list.length) {
            list.splice(index, 1)
            // Reassign to trigger onListChanged
            root.list = list.slice(0)
            root._persist()
        }
    }

    function editItem(index, content) {
        if (index >= 0 && index < list.length) {
            list[index].content = content
            // Reassign to trigger onListChanged
            root.list = list.slice(0)
            root._persist()
        }
    }

    function reorder(fromIndex, toIndex) {
        if (fromIndex < 0 || fromIndex >= list.length || toIndex < 0 || toIndex >= list.length || fromIndex === toIndex) return;
        const newList = list.slice(0)
        const [moved] = newList.splice(fromIndex, 1)
        newList.splice(toIndex, 0, moved)
        root.list = newList
        root._persist()
    }

    // Writes the list and pokes the main shell to reload, in case this ran
    // in a separate process (the Widget Manager's Hub "Tasks" editor).
    function _persist() {
        todoFileView.setText(JSON.stringify(root.list))
        Quickshell.execDetached(["qs", "-c", "ii", "ipc", "call", "todo", "reload"]);
    }

    function refresh() {
        todoFileView.reload()
    }

    Component.onCompleted: {
        refresh()
    }

    // Lets a separate process (the Widget Manager) tell this instance to
    // pick up changes it just wrote to the shared JSON file, via
    // `qs -c ii ipc call todo reload` (see _persist() above).
    IpcHandler {
        target: "todo"

        function reload(): void {
            root.refresh();
        }
    }

    FileView {
        id: todoFileView
        path: Qt.resolvedUrl(root.filePath)
        onLoaded: {
            const fileContents = todoFileView.text()
            root.list = JSON.parse(fileContents)
            console.log("[To Do] File loaded")
        }
        onLoadFailed: (error) => {
            if(error == FileViewError.FileNotFound) {
                console.log("[To Do] File not found, creating new file.")
                root.list = []
                root._persist()
            } else {
                console.log("[To Do] Error loading file: " + error)
            }
        }
    }
}

