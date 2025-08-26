package com.example.muse_app.muse.listeners

import com.choosemuse.libmuse.Muse
import com.choosemuse.libmuse.MuseConnectionListener

typealias ConnectionStatusHandler = (deviceId: String, muse: Muse) -> Unit

object ConnectionListenerFactory {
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


