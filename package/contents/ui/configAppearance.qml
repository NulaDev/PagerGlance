import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import QtQuick.Dialogs
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM
import org.kde.kquickcontrols as KQuickControls

KCM.SimpleKCM {
    id: page

    property alias cfg_style: styleCombo.currentIndex
    property alias cfg_showLabels: showLabels.checked
    property alias cfg_labelMode: labelCombo.currentIndex
    property alias cfg_labelPosition: labelPosCombo.currentIndex
    property alias cfg_showWindows: showWindows.checked
    property alias cfg_showIcons: showIcons.checked
    property alias cfg_iconScale: iconScaleSlider.value
    property alias cfg_showWindowCount: showCount.checked
    property alias cfg_cornerRadius: radiusSpin.value
    property alias cfg_spacing: spacingSpin.value
    property alias cfg_bgOpacity: bgOpacitySlider.value
    property alias cfg_backgroundMode: bgModeCombo.currentIndex
    property alias cfg_customImage: imageField.text
    property alias cfg_imageOpacity: imageOpacitySlider.value
    property alias cfg_dimInactive: dimInactive.checked
    property alias cfg_useCustomAccent: customAccent.checked
    property alias cfg_accentColor: accentButton.color
    property alias cfg_activeStyle: activeCombo.currentIndex
    property alias cfg_glow: glow.checked
    property alias cfg_dotSize: dotSizeSlider.value
    property alias cfg_dotStretch: dotStretchSlider.value
    property alias cfg_rowsMode: rowsModeCombo.currentIndex
    property alias cfg_customRows: rowsSpin.value
    property alias cfg_showAddButton: showAdd.checked

    readonly property bool isCards: styleCombo.currentIndex === 0
    readonly property bool isDots: styleCombo.currentIndex === 1

    Kirigami.FormLayout {

        // ---------- Style ----------
        QQC2.ComboBox {
            id: styleCombo
            Kirigami.FormData.label: i18n("Style:")
            model: [i18n("Cards (window previews)"), i18n("Dots"), i18n("Labels")]
        }

        QQC2.ComboBox {
            id: activeCombo
            Kirigami.FormData.label: i18n("Active desktop:")
            enabled: !page.isDots
            model: [i18n("Filled"), i18n("Outline"), i18n("Underline")]
        }

        QQC2.CheckBox {
            id: glow
            text: i18n("Glow around active desktop")
        }

        RowLayout {
            Kirigami.FormData.label: i18n("Accent color:")
            QQC2.CheckBox { id: customAccent; text: i18n("Custom") }
            KQuickControls.ColorButton {
                id: accentButton
                enabled: customAccent.checked
                showAlphaChannel: false
            }
            QQC2.Label {
                visible: !customAccent.checked
                text: i18n("(using theme highlight)")
                opacity: 0.7
            }
        }

        Item { Kirigami.FormData.isSection: true }

        // ---------- Labels ----------
        QQC2.CheckBox {
            id: showLabels
            Kirigami.FormData.label: i18n("Labels:")
            enabled: page.isCards
            text: i18n("Show desktop labels")
        }
        QQC2.ComboBox {
            id: labelCombo
            Kirigami.FormData.label: i18n("Label shows:")
            enabled: (page.isCards && showLabels.checked) || styleCombo.currentIndex === 2
            model: [i18n("Desktop number"), i18n("Desktop name")]
        }
        QQC2.ComboBox {
            id: labelPosCombo
            Kirigami.FormData.label: i18n("Label position:")
            enabled: page.isCards && showLabels.checked
            model: [i18n("Center"), i18n("Top-left corner")]
        }

        Item { Kirigami.FormData.isSection: true }

        // ---------- Cards ----------
        QQC2.CheckBox {
            id: showWindows
            Kirigami.FormData.label: i18n("Windows:")
            enabled: page.isCards
            text: i18n("Show window outlines")
        }
        QQC2.CheckBox {
            id: showIcons
            enabled: page.isCards && showWindows.checked
            text: i18n("Show application icons")
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Icon size:")
            enabled: page.isCards && showWindows.checked && showIcons.checked
            QQC2.Slider { id: iconScaleSlider; from: 30; to: 90; stepSize: 5; Layout.preferredWidth: Kirigami.Units.gridUnit * 10 }
            QQC2.Label { text: i18n("%1% of window", Math.round(iconScaleSlider.value)) }
        }
        QQC2.CheckBox {
            id: showCount
            enabled: page.isCards
            text: i18n("Show window count badge")
        }

        QQC2.ComboBox {
            id: bgModeCombo
            Kirigami.FormData.label: i18n("Desktop background:")
            enabled: page.isCards
            model: [i18n("Plain"), i18n("Current wallpaper (image wallpapers only)"), i18n("Custom image")]
        }
        RowLayout {
            visible: bgModeCombo.currentIndex === 2
            enabled: page.isCards
            QQC2.TextField {
                id: imageField
                Layout.preferredWidth: Kirigami.Units.gridUnit * 14
                placeholderText: i18n("file:///path/to/image.jpg")
            }
            QQC2.Button {
                icon.name: "document-open"
                text: i18n("Browse…")
                onClicked: fileDialog.open()
            }
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Image opacity:")
            visible: bgModeCombo.currentIndex !== 0
            enabled: page.isCards
            QQC2.Slider { id: imageOpacitySlider; from: 10; to: 100; stepSize: 5; Layout.preferredWidth: Kirigami.Units.gridUnit * 10 }
            QQC2.Label { text: Math.round(imageOpacitySlider.value) + "%" }
        }
        QQC2.CheckBox {
            id: dimInactive
            visible: bgModeCombo.currentIndex !== 0
            enabled: page.isCards
            text: i18n("Dim inactive desktops")
        }

        Item { Kirigami.FormData.isSection: true }

        // ---------- Dots ----------
        RowLayout {
            Kirigami.FormData.label: i18n("Dot size:")
            enabled: page.isDots
            QQC2.Slider { id: dotSizeSlider; from: 15; to: 90; stepSize: 5; Layout.preferredWidth: Kirigami.Units.gridUnit * 10 }
            QQC2.Label { text: Math.round(dotSizeSlider.value) + "%" }
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Active dot length:")
            enabled: page.isDots
            QQC2.Slider { id: dotStretchSlider; from: 1.0; to: 5.0; stepSize: 0.1; Layout.preferredWidth: Kirigami.Units.gridUnit * 10 }
            QQC2.Label { text: "×" + dotStretchSlider.value.toFixed(1) }
        }

        Item { Kirigami.FormData.isSection: true }

        // ---------- Geometry ----------
        QQC2.SpinBox {
            id: radiusSpin
            Kirigami.FormData.label: i18n("Corner radius:")
            from: 0; to: 24
        }
        QQC2.SpinBox {
            id: spacingSpin
            Kirigami.FormData.label: i18n("Spacing:")
            from: 0; to: 24
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Background opacity:")
            QQC2.Slider { id: bgOpacitySlider; from: 0; to: 60; stepSize: 1; Layout.preferredWidth: Kirigami.Units.gridUnit * 10 }
            QQC2.Label { text: Math.round(bgOpacitySlider.value) + "%" }
        }

        QQC2.ComboBox {
            id: rowsModeCombo
            Kirigami.FormData.label: i18n("Rows:")
            enabled: page.isCards
            model: [i18n("Follow KWin layout"), i18n("Custom")]
        }
        QQC2.SpinBox {
            id: rowsSpin
            enabled: page.isCards && rowsModeCombo.currentIndex === 1
            from: 1; to: 10
        }

        QQC2.CheckBox {
            id: showAdd
            Kirigami.FormData.label: i18n("Extras:")
            text: i18n("Show \"+\" button to add a desktop")
        }
    }

    FileDialog {
        id: fileDialog
        title: i18n("Choose a background image")
        nameFilters: [i18n("Images (*.png *.jpg *.jpeg *.webp *.bmp *.svg)")]
        onAccepted: imageField.text = selectedFile.toString()
    }
}
