// Kept in its own file: if plasma-pa's private module ever changes, only this part goes blank
import QtQuick
import org.kde.plasma.private.volume
QtObject {
    readonly property real percent: PreferredDevice.sink ? Math.round(PreferredDevice.sink.volume / PulseAudio.NormalVolume * 100) : NaN
    readonly property bool muted: PreferredDevice.sink ? PreferredDevice.sink.muted : false
}
