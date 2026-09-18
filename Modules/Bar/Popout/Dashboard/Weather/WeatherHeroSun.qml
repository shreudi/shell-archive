pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import qs.Core
import qs.Services
import qs.Components.Animations
import qs.Components.Visual

// Hero sun column: displays sunrise time at the top and sunset time at the bottom
// with Material icons and styled typography.
ColumnLayout {
    id: root

    // --- Public API ---
    property bool isOpen: false

    // --- Functions ---
    function resetEntrance() {
        sunAnim.reset();
    }

    function startEntrance() {
        sunAnim.start();
    }

    onIsOpenChanged: {
        if (!isOpen)
            return;
        resetEntrance();
        Qt.callLater(startEntrance);
    }

    Component.onCompleted: {
        if (isOpen)
            Qt.callLater(startEntrance);
    }

    spacing: 0

    FadeAnim {
        id: sunAnim

        target: root
        delayBase: 200
    }

    ColumnLayout {
        Layout.fillHeight: true
        Layout.alignment: Qt.AlignVCenter
        spacing: Theming.spacingMd

        // Top section: Sunrise
        ColumnLayout {
            spacing: Theming.spacingXs

            RowLayout {
                spacing: Math.round(4 * Theming.spacingMultiplier)

                MatusIcon {
                    text: "wb_twilight"
                    font.pixelSize: Theming.iconSizeLg
                    color: Theming.primaryContainerOn
                }

                Text {
                    text: "Sunrise"
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeNormal
                    font.weight: Theming.fontWeightMedium
                    color: Theming.withAlpha(Theming.primaryContainerOn, 0.70)
                }
            }

            Text {
                text: MatusWeatherService.sunrise || "--:--"
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeNormal
                font.weight: Theming.fontWeightBold
                color: Theming.primaryContainerOn
            }
        }

        // Bottom section: Sunset
        ColumnLayout {
            spacing: Theming.spacingXs

            RowLayout {
                spacing: Math.round(4 * Theming.spacingMultiplier)

                MatusIcon {
                    text: "nights_stay"
                    font.pixelSize: Theming.iconSizeLg
                    color: Theming.primaryContainerOn
                }

                Text {
                    text: "Sunset"
                    font.family: Theming.fontFamily
                    font.pixelSize: Theming.fontSizeNormal
                    font.weight: Theming.fontWeightMedium
                    color: Theming.withAlpha(Theming.primaryContainerOn, 0.70)
                }
            }

            Text {
                text: MatusWeatherService.sunset || "--:--"
                font.family: Theming.fontFamily
                font.pixelSize: Theming.fontSizeNormal
                font.weight: Theming.fontWeightBold
                color: Theming.primaryContainerOn
            }
        }
    }
}
