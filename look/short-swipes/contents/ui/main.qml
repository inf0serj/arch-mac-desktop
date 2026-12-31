import QtQuick
import org.kde.kwin

Item {
    id: root
    // Share of a full swipe. KWin itself needs 0.25.
    readonly property real enough: 0.1
    property var origin: null

    function moved() {
        if (!origin) origin = Workspace.currentDesktop;
    }

    function released(toRight, length) {
        settle.toRight = toRight;
        settle.length = length;
        settle.restart();
    }

    // KWin switches by itself after a long swipe, so wait and check first.
    Timer {
        id: settle
        property bool toRight
        property real length
        interval: 30
        onTriggered: {
            const stayed = Workspace.currentDesktop === root.origin;
            root.origin = null;
            if (!stayed || length < root.enough) return;
            if (toRight) Workspace.slotSwitchDesktopRight();
            else Workspace.slotSwitchDesktopLeft();
        }
    }

    component Swipe: SwipeGestureHandler {
        property real last: 0
        function end() {
            if (last > 0) root.released(direction === SwipeGestureHandler.Left, last);
            last = 0;
        }
        fingerCount: 3
        onProgressChanged: if (progress > 0) { last = progress; root.moved(); }
        onActivated: end()
        onCancelled: end()
    }

    Swipe { direction: SwipeGestureHandler.Left }
    Swipe { direction: SwipeGestureHandler.Right }
}
