package com.example.muse_app.muse.listeners

import com.choosemuse.libmuse.Muse
import com.choosemuse.libmuse.MuseDataListener
import com.choosemuse.libmuse.MuseDataPacket
import com.choosemuse.libmuse.MuseDataPacketType
import com.choosemuse.libmuse.MuseArtifactPacket

typealias DataHandler = (deviceId: String, type: MuseDataPacketType, payload: Map<String, Any>) -> Unit

object DataListenerFactory {
    fun create(deviceId: String, type: MuseDataPacketType, onData: DataHandler): MuseDataListener {
        return object : MuseDataListener() {
            override fun receiveMuseDataPacket(packet: MuseDataPacket, muse: Muse) {
                // Defer detailed payload shaping until streaming is finalized
                onData(deviceId, type, emptyMap())
            }

            override fun receiveMuseArtifactPacket(packet: MuseArtifactPacket, muse: Muse) {
                // No-op for now
            }
        }
    }
}


