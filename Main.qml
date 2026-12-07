import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: window
    width: 420
    height: 860
    visible: true
    title: "Sadi CNC Professional"
    color: "#101317"

    property int selectedTab: 0

    readonly property color gold: "#D6AD62"
    readonly property color panel: "#1A2026"
    readonly property color muted: "#8D98A4"
    readonly property color line: "#303943"

    header: Rectangle {
        color: "#151A20"
        height: 76
        border.color: window.line
        border.width: 1

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 20
            anchors.rightMargin: 20
            spacing: 12

            Rectangle {
                width: 42
                height: 42
                radius: 12
                color: "#29251E"
                border.color: window.gold
                border.width: 1

                Text {
                    anchors.centerIn: parent
                    text: "S"
                    color: window.gold
                    font.pixelSize: 24
                    font.bold: true
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 2

                Text {
                    text: "SADI CNC"
                    color: "#F2F3F4"
                    font.pixelSize: 17
                    font.bold: true
                    font.letterSpacing: 1.5
                }

                Text {
                    text: "PROFESSIONAL  •  ANDROID"
                    color: window.muted
                    font.pixelSize: 9
                    font.letterSpacing: 1.2
                }
            }

            Rectangle {
                radius: 8
                color: "#222A25"
                border.color: "#435A49"
                implicitWidth: statusLabel.implicitWidth + 18
                implicitHeight: 28

                Text {
                    id: statusLabel
                    anchors.centerIn: parent
                    text: "آزمایشی"
                    color: "#A8C9AE"
                    font.pixelSize: 11
                }
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 18
        spacing: 16

        ColumnLayout {
            Layout.fillWidth: true
            spacing: 5

            Text {
                text: "میز کار"
                color: "#F4F1EA"
                font.pixelSize: 27
                font.bold: true
            }

            Text {
                text: "محیط یکپارچه طراحی و آماده‌سازی ماشین‌کاری"
                color: window.muted
                font.pixelSize: 13
                wrapMode: Text.WordWrap
                Layout.fillWidth: true
            }
        }

        Rectangle {
            Layout.fillWidth: true
            Layout.preferredHeight: 176
            radius: 18
            color: window.panel
            border.color: window.line

            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 10

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        text: "پروژه فعال"
                        color: window.muted
                        font.pixelSize: 12
                    }

                    Item { Layout.fillWidth: true }

                    Text {
                        text: "نسخه 0.1"
                        color: window.gold
                        font.pixelSize: 11
                    }
                }

                Text {
                    text: "هنوز پروژه‌ای باز نشده"
                    color: "#F0F1F2"
                    font.pixelSize: 19
                    font.bold: true
                }

                Text {
                    text: "در نسخه‌های بعدی می‌توانی مدل سه‌بعدی قطعه را وارد و تنظیمات ماشین‌کاری را تعریف کنی."
                    color: window.muted
                    font.pixelSize: 12
                    wrapMode: Text.WordWrap
                    Layout.fillWidth: true
                }

                Item { Layout.fillHeight: true }

                Button {
                    text: "ایجاد پروژه جدید"
                    Layout.fillWidth: true
                    implicitHeight: 46

                    background: Rectangle {
                        radius: 11
                        color: window.gold
                    }

                    contentItem: Text {
                        text: parent.text
                        color: "#17191C"
                        font.pixelSize: 14
                        font.bold: true
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }

                    onClicked: infoDialog.open()
                }
            }
        }

        Text {
            text: "ابزارهای اصلی"
            color: "#F4F1EA"
            font.pixelSize: 17
            font.bold: true
        }

        GridLayout {
            Layout.fillWidth: true
            columns: 2
            rowSpacing: 12
            columnSpacing: 12

            Repeater {
                model: [
                    { title: "مدل سه‌بعدی", detail: "نمایش و بررسی قطعه", symbol: "3D" },
                    { title: "فایل‌های CAD", detail: "ورود STEP و DXF", symbol: "CAD" },
                    { title: "آماده‌سازی CAM", detail: "خام‌قطعه و ابزار", symbol: "CAM" },
                    { title: "تنظیمات ماشین", detail: "محورها و کنترلر", symbol: "CNC" }
                ]

                delegate: Rectangle {
                    required property var modelData
                    Layout.fillWidth: true
                    Layout.preferredHeight: 112
                    radius: 15
                    color: window.panel
                    border.color: window.line

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 13
                        spacing: 7

                        Text {
                            text: modelData.symbol
                            color: window.gold
                            font.pixelSize: 18
                            font.bold: true
                        }

                        Text {
                            text: modelData.title
                            color: "#F0F1F2"
                            font.pixelSize: 13
                            font.bold: true
                        }

                        Text {
                            text: modelData.detail
                            color: window.muted
                            font.pixelSize: 10
                        }
                    }
                }
            }
        }

        Item { Layout.fillHeight: true }

        Rectangle {
            Layout.fillWidth: true
            height: 1
            color: window.line
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 8

            Text {
                text: "SADI CNC"
                color: window.gold
                font.pixelSize: 10
                font.bold: true
            }

            Item { Layout.fillWidth: true }

            Text {
                text: "ساخت مرحله‌ای • ایمنی در اولویت"
                color: window.muted
                font.pixelSize: 10
            }
        }
    }

    Dialog {
        id: infoDialog
        modal: true
        anchors.centerIn: parent
        width: Math.min(window.width - 36, 340)
        title: "شروع پروژه"
        standardButtons: Dialog.Ok

        contentItem: Text {
            text: "ساخت و ذخیره پروژه در مرحله بعد اضافه می‌شود. این نسخه فقط پوسته اولیه برنامه است."
            color: "#E8E9EA"
            wrapMode: Text.WordWrap
            padding: 8
        }

        background: Rectangle {
            color: "#20262D"
            radius: 14
            border.color: window.gold
        }
    }
}
