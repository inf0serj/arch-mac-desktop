import QtQuick
import org.kde.kwin

Item {
    DBusCall {
        id: search
        service: "org.kde.krunner"
        path: "/App"
        dbusInterface: "org.kde.krunner.App"
        method: "display"
    }

    PinchGestureHandler {
        direction: PinchGestureHandler.Contracting
        fingerCount: 4
        onActivated: search.call()
    }
}
