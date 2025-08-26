package com.example.muse_app.bridge.events

sealed interface AppEvent {
    data class PermissionStatus(
        val allGranted: Boolean,
        val permissions: Map<String, Boolean>
    ) : AppEvent

    data class ScanStatus(
        val status: String,
        val message: String,
        val timestamp: Long = System.currentTimeMillis()
    ) : AppEvent

    data class DeviceDiscovery(
        val devices: List<Map<String, Any>>,
        val totalCount: Int,
        val scanActive: Boolean,
        val timestamp: Long = System.currentTimeMillis()
    ) : AppEvent

    data class ConnectionStatus(
        val deviceInfo: Map<String, Any>
    ) : AppEvent

    data class Error(
        val type: String,
        val error: String,
        val details: String? = null,
        val deviceId: String? = null
    ) : AppEvent

    data class DataPacket(
        val deviceId: String,
        val type: String,
        val payload: Map<String, Any>,
        val timestamp: Long = System.currentTimeMillis()
    ) : AppEvent
}


