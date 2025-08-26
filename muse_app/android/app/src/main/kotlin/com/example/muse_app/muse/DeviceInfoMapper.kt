package com.example.muse_app.muse

import com.choosemuse.libmuse.Muse
import com.example.muse_app.config.Constants

object DeviceInfoMapper {
    fun build(muse: Muse, includeExtendedInfo: Boolean = false): Map<String, Any> {
        val baseInfo = mapOf(
            "id" to muse.macAddress,
            "name" to (muse.getName() ?: Constants.Defaults.UNKNOWN),
            "address" to muse.macAddress,
            "connectionState" to muse.getConnectionState().toString(),
            "model" to (muse.getModel()?.toString() ?: Constants.Defaults.UNKNOWN),
            "firmwareVersion" to Constants.Defaults.UNKNOWN
        )
        return if (includeExtendedInfo) {
            baseInfo + mapOf(
                "isConnected" to (muse.getConnectionState() == com.choosemuse.libmuse.ConnectionState.CONNECTED),
                "rssi" to Constants.Defaults.DEFAULT_RSSI,
                "batteryLevel" to Constants.Defaults.UNKNOWN,
                "lastSeen" to System.currentTimeMillis(),
                "isPaired" to false
            )
        } else {
            baseInfo
        }
    }
}


