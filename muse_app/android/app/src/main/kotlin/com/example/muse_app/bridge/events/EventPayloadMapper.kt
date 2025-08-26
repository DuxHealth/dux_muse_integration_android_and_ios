package com.example.muse_app.bridge.events

import com.example.muse_app.config.Constants

object EventPayloadMapper {
    fun toTypeAndPayload(event: AppEvent): Pair<String, Map<String, Any>> = when (event) {
        is AppEvent.PermissionStatus -> Constants.EventTypes.PERMISSION_STATUS to mapOf(
            "status" to if (event.allGranted) Constants.Status.GRANTED else Constants.Status.DENIED,
            "permissions" to event.permissions,
            "allGranted" to event.allGranted
        )
        is AppEvent.ScanStatus -> Constants.EventTypes.SCAN_STATUS to mapOf(
            "status" to event.status,
            "timestamp" to event.timestamp,
            "message" to event.message
        )
        is AppEvent.DeviceDiscovery -> Constants.EventTypes.DEVICE_DISCOVERY to mapOf(
            "devices" to event.devices,
            "totalCount" to event.totalCount,
            "timestamp" to event.timestamp,
            "scanActive" to event.scanActive
        )
        is AppEvent.ConnectionStatus -> Constants.EventTypes.CONNECTION_STATUS to event.deviceInfo
        is AppEvent.Error -> event.type to buildMap<String, Any> {
            put("error", event.error)
            event.details?.let { put("details", it) }
            event.deviceId?.let { put("deviceId", it) }
        }
        is AppEvent.DataPacket -> Constants.EventTypes.DATA_PACKET to mapOf(
            "deviceId" to event.deviceId,
            "type" to event.type,
            "payload" to event.payload,
            "timestamp" to event.timestamp
        )
    }
}


