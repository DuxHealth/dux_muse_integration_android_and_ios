package com.example.muse_app.muse.listeners

import com.choosemuse.libmuse.Muse
import com.choosemuse.libmuse.MuseConnectionListener

/**
 * Type alias for connection status change handlers.
 * 
 * @param deviceId The ID of the device whose connection status changed
 * @param muse The Muse device instance
 */
typealias ConnectionStatusHandler = (deviceId: String, muse: Muse) -> Unit

/**
 * Factory object for creating MuseConnectionListener instances.
 * Provides a convenient way to create connection listeners with custom status handlers.
 */
object ConnectionListenerFactory {
    /**
     * Creates a MuseConnectionListener with a custom status handler.
     * 
     * @param deviceId The device ID to associate with this listener
     * @param onStatus The handler to call when connection status changes
     * @return A configured MuseConnectionListener instance
     */
    fun create(deviceId: String, onStatus: ConnectionStatusHandler): MuseConnectionListener {
        return object : MuseConnectionListener() {
            override fun receiveMuseConnectionPacket(
                packet: com.choosemuse.libmuse.MuseConnectionPacket?,
                muse: Muse?
            ) {
                muse?.let { onStatus(deviceId, it) }
            }
        }
    }
}


