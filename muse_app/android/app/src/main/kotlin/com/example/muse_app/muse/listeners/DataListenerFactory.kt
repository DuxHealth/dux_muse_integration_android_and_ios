package com.example.muse_app.muse.listeners

import com.choosemuse.libmuse.Muse
import com.choosemuse.libmuse.MuseDataListener
import com.choosemuse.libmuse.MuseDataPacket
import com.choosemuse.libmuse.MuseDataPacketType
import com.choosemuse.libmuse.MuseArtifactPacket
import com.choosemuse.libmuse.Eeg
import com.choosemuse.libmuse.Ppg
import com.choosemuse.libmuse.Optics
import com.example.muse_app.utils.DuxMuseLogger as MuseLogger

typealias DataHandler = (deviceId: String, type: MuseDataPacketType, payload: Map<String, Any>) -> Unit
typealias ConnectionStateChecker = (deviceId: String) -> Boolean

object DataListenerFactory {
    private const val TAG = "DataListenerFactory"
    
    fun create(deviceId: String, type: MuseDataPacketType, onData: DataHandler, isConnected: ConnectionStateChecker): MuseDataListener {
        return object : MuseDataListener() {
            override fun receiveMuseDataPacket(packet: MuseDataPacket, muse: Muse) {
                try {
                    // Check if device is still connected before processing
                    if (!isConnected(deviceId)) {
                        // Log info level message about stopping packet processing
                        MuseLogger.i("Stopping packet processing for disconnected device $deviceId (type: ${type.name})", TAG)
                        return
                    }
                    
                    val payload = when (type) {
                        MuseDataPacketType.EEG -> buildEegPayload(packet)
                        MuseDataPacketType.PPG -> buildPpgPayload(packet, muse)
                        MuseDataPacketType.OPTICS -> buildOpticsPayload(packet)
                        MuseDataPacketType.BATTERY -> buildBatteryPayload(packet)
                        // Quality measurement packet types
                        MuseDataPacketType.IS_GOOD -> buildEegQualityPayload(packet)
                        MuseDataPacketType.IS_PPG_GOOD -> buildPpgQualityPayload(packet)
                        MuseDataPacketType.IS_HEART_GOOD -> buildHeartQualityPayload(packet)
                        else -> emptyMap()
                    }
                    onData(deviceId, type, payload)
                } catch (_: Throwable) {
                    // Avoid crashing listener; skip malformed packets
                }
            }

            override fun receiveMuseArtifactPacket(packet: MuseArtifactPacket, muse: Muse) {
                try {
                    // Only emit artifacts if we're registered for ARTIFACTS type
                    if (type == MuseDataPacketType.ARTIFACTS) {
                        val payload = buildArtifactPayload(packet)
                        onData(deviceId, type, payload)
                    }
                } catch (_: Throwable) {
                    // Avoid crashing listener; skip malformed packets
                }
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
        
        // AUX channels - guard each call in case channel is unsupported for this model/preset
        try { channels["AUX_LEFT"] = packet.getEegChannelValue(Eeg.AUX_LEFT) } catch (_: Throwable) {}
        try { channels["AUX_RIGHT"] = packet.getEegChannelValue(Eeg.AUX_RIGHT) } catch (_: Throwable) {}
        try { channels["AUX1"] = packet.getEegChannelValue(Eeg.AUX1) } catch (_: Throwable) {}
        try { channels["AUX2"] = packet.getEegChannelValue(Eeg.AUX2) } catch (_: Throwable) {}
        try { channels["AUX3"] = packet.getEegChannelValue(Eeg.AUX3) } catch (_: Throwable) {}
        try { channels["AUX4"] = packet.getEegChannelValue(Eeg.AUX4) } catch (_: Throwable) {}
        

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

    /**
     * Build EEG quality payload from IS_GOOD packet.
     * Provides per-channel electrode contact quality (treat >0.5 as true).
     */
    private fun buildEegQualityPayload(packet: MuseDataPacket): Map<String, Any> {
        val channels = linkedMapOf<String, Boolean>()
        // EEG quality channels - treat values >0.5 as good contact
        channels["EEG1"] = packet.getEegChannelValue(Eeg.EEG1) > 0.5
        channels["EEG2"] = packet.getEegChannelValue(Eeg.EEG2) > 0.5
        channels["EEG3"] = packet.getEegChannelValue(Eeg.EEG3) > 0.5
        channels["EEG4"] = packet.getEegChannelValue(Eeg.EEG4) > 0.5
        // AUX quality if provided by device/preset - treat values >0.5 as good contact
        try { channels["AUX_LEFT"] = packet.getEegChannelValue(Eeg.AUX_LEFT) > 0.5 } catch (_: Throwable) {}
        try { channels["AUX_RIGHT"] = packet.getEegChannelValue(Eeg.AUX_RIGHT) > 0.5 } catch (_: Throwable) {}
        try { channels["AUX1"] = packet.getEegChannelValue(Eeg.AUX1) > 0.5 } catch (_: Throwable) {}
        try { channels["AUX2"] = packet.getEegChannelValue(Eeg.AUX2) > 0.5 } catch (_: Throwable) {}
        try { channels["AUX3"] = packet.getEegChannelValue(Eeg.AUX3) > 0.5 } catch (_: Throwable) {}
        try { channels["AUX4"] = packet.getEegChannelValue(Eeg.AUX4) > 0.5 } catch (_: Throwable) {}
        return mapOf(
            "timestamp" to packet.timestamp(),
            "channels" to channels
        )
    }

    /**
     * Build PPG quality payload from IS_PPG_GOOD packet.
     * Provides per-channel PPG signal quality (treat >0.5 as true).
     */
    private fun buildPpgQualityPayload(packet: MuseDataPacket): Map<String, Any> {
        // For IS_PPG_GOOD packets, use generic values() list (index order: IR, RED, AMBIENT)
        val vals = try { packet.values() } catch (_: Throwable) { arrayListOf<Double>() }
        val ir = if (vals.size > 0) vals[0] else 0.0
        val red = if (vals.size > 1) vals[1] else 0.0
        val ambient = if (vals.size > 2) vals[2] else 0.0
        val channels = linkedMapOf<String, Boolean>(
            "IR" to (ir > 0.5),
            "RED" to (red > 0.5),
            "AMBIENT" to (ambient > 0.5)
        )
        return mapOf(
            "timestamp" to packet.timestamp(),
            "channels" to channels
        )
    }

    /**
     * Build heart quality payload from IS_HEART_GOOD packet.
     * Provides single boolean for heart rate signal quality.
     */
    private fun buildHeartQualityPayload(packet: MuseDataPacket): Map<String, Any> {
        // For IS_HEART_GOOD packets, use first value in values() as boolean-like quality
        val vals = try { packet.values() } catch (_: Throwable) { arrayListOf<Double>() }
        val isHeartSignalGood = if (vals.isNotEmpty()) vals[0] > 0.5 else true
        return mapOf(
            "timestamp" to packet.timestamp(),
            "isHeartSignalGood" to isHeartSignalGood
        )
    }

    /**
     * Build artifact payload from MuseArtifactPacket.
     * Provides headband fit, blink, and jaw clench detection.
     */
    private fun buildArtifactPayload(packet: MuseArtifactPacket): Map<String, Any> {
        return mapOf(
            "timestamp" to packet.timestamp,
            "headbandOn" to packet.headbandOn,
            "blink" to packet.blink,
            "jawClench" to packet.jawClench
        )
    }
}


