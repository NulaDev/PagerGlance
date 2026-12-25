import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import org.kde.kcmutils as KCM

KCM.SimpleKCM {
    id: page

    property alias cfg_animationsEnabled: animEnabled.checked
    property alias cfg_animationDuration: durSlider.value
    property alias cfg_highlightMotion: motionCombo.currentIndex
    property alias cfg_animationStyle: animStyleCombo.currentIndex
    property alias cfg_hoverZoom: hoverZoom.checked
    property alias cfg_wheelEnabled: wheelEnabled.checked
    property alias cfg_wheelWrap: wrapCombo.currentIndex
    property alias cfg_invertWheel: invertWheel.checked
    property alias cfg_clickCurrentAction: clickCurrent.currentIndex
    property alias cfg_middleClickAction: middleClick.currentIndex
    property alias cfg_windowClickActivates: winClick.checked
    property alias cfg_dragWindows: dragWindows.checked
    property alias cfg_animateWindows: animateWindows.checked
    property alias cfg_onlyCurrentScreen: onlyScreen.checked
    property alias cfg_showTooltip: tooltip.checked

    readonly property var actions: [i18n("Do nothing"), i18n("Open Overview"), i18n("Open Desktop Grid"),
                                    i18n("Present all windows"), i18n("Show Desktop")]

    Kirigami.FormLayout {

        QQC2.CheckBox {
            id: animEnabled
            Kirigami.FormData.label: i18n("Animations:")
            text: i18n("Enable animations")
        }
        QQC2.ComboBox {
            id: motionCombo
            Kirigami.FormData.label: i18n("Switch animation:")
            enabled: animEnabled.checked
            model: [i18n("Follow KWin setting"), i18n("Slide"), i18n("Fade"), i18n("Instant")]
        }
        QQC2.ComboBox {
            id: animStyleCombo
            Kirigami.FormData.label: i18n("Slide style:")
            enabled: animEnabled.checked && motionCombo.currentIndex !== 2 && motionCombo.currentIndex !== 3
            model: [i18n("Smooth"), i18n("Liquid (stretches while moving)"), i18n("Bouncy")]
        }
        RowLayout {
            Kirigami.FormData.label: i18n("Speed:")
            enabled: animEnabled.checked
            QQC2.Label { text: i18n("Fast") }
            QQC2.Slider { id: durSlider; from: 100; to: 700; stepSize: 10; Layout.preferredWidth: Kirigami.Units.gridUnit * 10 }
            QQC2.Label { text: i18n("Slow") }
            QQC2.Label { text: Math.round(durSlider.value) + " ms"; opacity: 0.7 }
        }
        QQC2.CheckBox {
            id: hoverZoom
            text: i18n("Zoom desktop on hover")
        }

        Item { Kirigami.FormData.isSection: true }

        QQC2.ComboBox {
            id: clickCurrent
            Kirigami.FormData.label: i18n("Click on current desktop:")
            model: page.actions
        }
        QQC2.ComboBox {
            id: middleClick
            Kirigami.FormData.label: i18n("Middle-click:")
            model: page.actions
        }
        QQC2.CheckBox {
            id: winClick
            Kirigami.FormData.label: i18n("Windows:")
            text: i18n("Clicking a window activates it")
        }
        QQC2.CheckBox {
            id: dragWindows
            text: i18n("Drag windows between desktops")
        }
        QQC2.CheckBox {
            id: animateWindows
            enabled: animEnabled.checked
            text: i18n("Animate window outlines when windows move")
        }
        QQC2.CheckBox {
            id: onlyScreen
            text: i18n("Only show windows from this screen")
        }

        Item { Kirigami.FormData.isSection: true }

        QQC2.CheckBox {
            id: wheelEnabled
            Kirigami.FormData.label: i18n("Mouse wheel:")
            text: i18n("Scroll to switch desktops")
        }
        QQC2.CheckBox {
            id: invertWheel
            enabled: wheelEnabled.checked
            text: i18n("Invert scroll direction")
        }
        QQC2.ComboBox {
            id: wrapCombo
            Kirigami.FormData.label: i18n("Wrap around:")
            enabled: wheelEnabled.checked
            model: [i18n("Follow system setting"), i18n("Always"), i18n("Never")]
        }

        Item { Kirigami.FormData.isSection: true }

        QQC2.CheckBox {
            id: tooltip
            Kirigami.FormData.label: i18n("Tooltip:")
            text: i18n("Show window list on hover")
        }
    }
}
