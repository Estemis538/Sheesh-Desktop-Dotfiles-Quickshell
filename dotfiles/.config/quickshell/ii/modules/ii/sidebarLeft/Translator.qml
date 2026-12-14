import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions
import qs.modules.ii.sidebarLeft.translator
import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

/**
 * Translator widget with the `trans` commandline tool.
 *
 * Both text boxes are editable. Whichever one the user last typed/pasted/cleared
 * text in becomes the "source": its language and text are sent to `trans`, and the
 * result is written into the other box.
 */
Item {
    id: root

    // Sizes
    property real padding: 4

    // Which box currently drives the translation: "top" or "bottom"
    property string activeSide: "bottom"
    readonly property var activeCanvas: activeSide === "top" ? topCanvas : bottomCanvas
    readonly property var otherCanvas: activeSide === "top" ? bottomCanvas : topCanvas
    readonly property string activeLanguage: activeSide === "top" ? root.topLanguage : root.bottomLanguage
    readonly property string otherLanguage: activeSide === "top" ? root.bottomLanguage : root.topLanguage

    // Widget variables
    property list<string> languages: []

    // Options. Kept under the same config keys as before: "target" is the top box,
    // "source" is the bottom box, matching their original on-screen positions.
    property string topLanguage: Config.options.language.translator.targetLanguage
    property string bottomLanguage: Config.options.language.translator.sourceLanguage

    // States
    property bool showLanguageSelector: false
    property bool languageSelectorIsTop: false // true when picking the top box's language

    function showLanguageSelectorDialog(isTop: bool) {
        root.languageSelectorIsTop = isTop;
        root.showLanguageSelector = true;
    }

    onFocusChanged: (focus) => {
        if (focus) {
            root.activeCanvas.textArea.forceActiveFocus();
        }
    }

    // ---- Translation requests ----
    // Every edit makes a new numbered request. Only the answer to the newest request is
    // written into the other box, and a running request is never killed (killing it used
    // to write an empty result and could leave the new request un-started).
    property int requestSerial: 0
    property bool requestPending: false

    Timer {
        id: translateTimer
        interval: 250
        repeat: false
        onTriggered: root.requestTranslation()
    }

    function requestTranslation() {
        const text = root.activeCanvas.text.trim();
        root.requestSerial++;
        if (text.length === 0) {
            root.requestPending = false;
            root.otherCanvas.setTextSilently("");
            return;
        }
        if (translateProc.running) {
            // Wait for the current one; the newest text is sent when it finishes.
            root.requestPending = true;
            return;
        }
        translateProc.serial = root.requestSerial;
        translateProc.requestSide = root.activeSide;
        translateProc.command = ["python3", Quickshell.shellPath("scripts/translate.py"),
            text, root.activeLanguage, root.otherLanguage];
        translateProc.running = true;
    }

    Process {
        id: translateProc
        property int serial: 0
        property string requestSide: "bottom"
        stdout: StdioCollector { id: translateOut }
        onExited: (exitCode, exitStatus) => {
            // Write into the box that was on the receiving end of this request, and only
            // if nothing newer was typed since; failed requests keep the previous text.
            const result = translateOut.text.trim();
            if (translateProc.serial === root.requestSerial && exitCode === 0 && result.length > 0) {
                const targetCanvas = translateProc.requestSide === "top" ? bottomCanvas : topCanvas;
                targetCanvas.setTextSilently(result);
            }
            if (root.requestPending) {
                root.requestPending = false;
                Qt.callLater(root.requestTranslation);
            }
        }
    }

    // Changing a language re-translates the current text
    onTopLanguageChanged: translateTimer.restart()
    onBottomLanguageChanged: translateTimer.restart()

    Process {
        id: getLanguagesProc
        command: ["trans", "-list-languages", "-no-bidi"]
        running: true
        stdout: StdioCollector {
            onStreamFinished: {
                // "auto" first, then the rest alphabetically
                const langs = text.split("\n").map(l => l.trim())
                    .filter(l => l.length > 0 && l !== "auto")
                    .sort((a, b) => a.localeCompare(b));
                langs.unshift("auto");
                root.languages = langs;
            }
        }
    }

    ColumnLayout {
        anchors {
            fill: parent
            margins: root.padding
        }
        spacing: 8

        LanguageSelectorButton { // Top language button
            id: topLanguageButton
            displayText: root.topLanguage
            onClicked: {
                root.showLanguageSelectorDialog(true);
            }
        }

        TextCanvas { // Top box: writable, shows translation when the bottom box is the source
            id: topCanvas
            placeholderText: Translation.tr("Type here, or see the translation here...")
            onTextEdited: {
                root.activeSide = "top";
                translateTimer.restart();
            }

            TextCanvasButton {
                materialIcon: "content_paste"
                onClicked: topCanvas.text = Quickshell.clipboardText
            }
            TextCanvasButton {
                materialIcon: "content_copy"
                enabled: topCanvas.text.trim().length > 0
                onClicked: Quickshell.clipboardText = topCanvas.text
            }
            TextCanvasButton {
                materialIcon: "close"
                enabled: topCanvas.text.length > 0
                onClicked: topCanvas.text = ""
            }
        }

        LanguageSelectorButton { // Bottom language button
            id: bottomLanguageButton
            displayText: root.bottomLanguage
            onClicked: {
                root.showLanguageSelectorDialog(false);
            }
        }

        TextCanvas { // Bottom box: writable, shows translation when the top box is the source
            id: bottomCanvas
            placeholderText: Translation.tr("Type here, or see the translation here...")
            onTextEdited: {
                root.activeSide = "bottom";
                translateTimer.restart();
            }

            TextCanvasButton {
                materialIcon: "content_paste"
                onClicked: bottomCanvas.text = Quickshell.clipboardText
            }
            TextCanvasButton {
                materialIcon: "content_copy"
                enabled: bottomCanvas.text.trim().length > 0
                onClicked: Quickshell.clipboardText = bottomCanvas.text
            }
            TextCanvasButton {
                materialIcon: "close"
                enabled: bottomCanvas.text.length > 0
                onClicked: bottomCanvas.text = ""
            }
        }
    }

    Loader {
        anchors.fill: parent
        active: root.showLanguageSelector
        visible: root.showLanguageSelector
        z: 9999
        sourceComponent: SelectionDialog {
            id: languageSelectorDialog
            titleText: Translation.tr("Select Language")
            searchPlaceholderText: Translation.tr("Search languages...")
            items: root.languages
            defaultChoice: root.languageSelectorIsTop ? root.topLanguage : root.bottomLanguage
            onCanceled: () => {
                root.showLanguageSelector = false;
            }
            onSelected: (result) => {
                root.showLanguageSelector = false;
                if (!result || result.length === 0) return; // No selection made

                if (root.languageSelectorIsTop) {
                    root.topLanguage = result;
                    Config.options.language.translator.targetLanguage = result; // Save to config
                } else {
                    root.bottomLanguage = result;
                    Config.options.language.translator.sourceLanguage = result; // Save to config
                }

                translateTimer.restart(); // Restart translation after language change
            }
        }
    }
}
