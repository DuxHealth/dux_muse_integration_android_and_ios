package com.example.muse_app.muse.listeners

import com.choosemuse.libmuse.Muse
import com.choosemuse.libmuse.MuseDataListener
import com.choosemuse.libmuse.MuseDataPacket
import com.choosemuse.libmuse.MuseDataPacketType
import com.choosemuse.libmuse.MuseArtifactPacket
import com.choosemuse.libmuse.Eeg
import com.choosemuse.libmuse.Ppg
import com.choosemuse.libmuse.Optics

typealias DataHandler = (deviceId: String, type: MuseDataPacketType, payload: Map<String, Any>) -> Unit

object DataListenerFactory {
    fun create(deviceId: String, type: MuseDataPacketType, onData: DataHandler): MuseDataListener {
        return object : MuseDataListener() {
            override fun receiveMuseDataPacket(packet: MuseDataPacket, muse: Muse) {
                try {
                    val payload = when (type) {
                        MuseDataPacketType.EEG -> buildEegPayload(packet)
                        MuseDataPacketType.PPG -> buildPpgPayload(packet, muse)
                        MuseDataPacketType.OPTICS -> buildOpticsPayload(packet)
                        MuseDataPacketType.BATTERY -> buildBatteryPayload(packet)
                        else -> emptyMap()
                    }
                    onData(deviceId, type, payload)
                } catch (_: Throwable) {
                    // Avoid crashing listener; skip malformed packets
                }
            }

            override fun receiveMuseArtifactPacket(packet: MuseArtifactPacket, muse: Muse) {
                // No-op for now
            }
        }
    }

    private fun buildEegPayload(packet: MuseDataPacket): Map<String, Any> {
        val channels = linkedMapOf<String, Double>()
        // Common EEG channels (SDK enum Eeg.*)
        channels["EEG1"] = packet.getEegChannelValue(Eeg.EEG1)
        channels["EEG2"] = packet.getEegChannelValue(Eeg.EEG2)
        channels["EEG3"] = packet.getEegChannelValue(Eeg.EEG3)
        channels["EEG4"] = packet.getEegChannelValue(Eeg.EEG4)
        return mapOf(
            "timestamp" to packet.timestamp(),
            "channels" to channels
        )
    }

    private fun buildPpgPayload(packet: MuseDataPacket, muse: Muse): Map<String, Any> {
        val ir = packet.getPpgChannelValue(Ppg.IR)
        val red = packet.getPpgChannelValue(Ppg.RED)
        val ambient = packet.getPpgChannelValue(Ppg.AMBIENT)
        val channels = linkedMapOf<String, Any>(
            "IR" to ir,
            "RED" to red,
            "AMBIENT" to ambient
        )
        // Optional: include microamps conversion
        val irUa = packet.getPpgMicroamps(muse.model, ir)
        val redUa = packet.getPpgMicroamps(muse.model, red)
        val ambientUa = packet.getPpgMicroamps(muse.model, ambient)
        channels["IR_microamps"] = irUa
        channels["RED_microamps"] = redUa
        channels["AMBIENT_microamps"] = ambientUa
        return mapOf(
            "timestamp" to packet.timestamp(),
            "channels" to channels
        )
    }

    private fun buildOpticsPayload(packet: MuseDataPacket): Map<String, Any> {
        // Try common optics channel indices present in SDK
        val channels = linkedMapOf<String, Double>()
        // OPTICS1..OPTICS4 are typical; guard with try blocks per call to avoid SIGABRT on mismatch
        try { channels["OPTICS1"] = packet.getOpticsChannelValue(Optics.OPTICS1) } catch (_: Throwable) {}
        try { channels["OPTICS2"] = packet.getOpticsChannelValue(Optics.OPTICS2) } catch (_: Throwable) {}
        try { channels["OPTICS3"] = packet.getOpticsChannelValue(Optics.OPTICS3) } catch (_: Throwable) {}
        try { channels["OPTICS4"] = packet.getOpticsChannelValue(Optics.OPTICS4) } catch (_: Throwable) {}
        return mapOf(
            "timestamp" to packet.timestamp(),
            "channels" to channels
        )
    }

    private fun buildBatteryPayload(packet: MuseDataPacket): Map<String, Any> {
        return mapOf(
            "timestamp" to packet.timestamp(),
            "battery_level" to packet.getBatteryValue(com.choosemuse.libmuse.Battery.CHARGE_PERCENTAGE_REMAINING)
        )
    }
}


