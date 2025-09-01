package com.example.muse_app.muse

import android.content.Context
import com.choosemuse.libmuse.Muse
import com.choosemuse.libmuse.MuseListener
import com.choosemuse.libmuse.MuseConnectionListener
import com.choosemuse.libmuse.MuseErrorListener
import com.choosemuse.libmuse.MuseManagerAndroid
import com.example.muse_app.config.Constants
import com.example.muse_app.muse.listeners.ConnectionListenerFactory
import com.example.muse_app.muse.listeners.ErrorListenerFactory
import com.example.muse_app.muse.listeners.DataListenerFactory
import com.example.muse_app.utils.DuxMuseLogger as MuseLogger
import com.example.muse_app.bridge.events.AppEvent

class MuseService(
    private val context: Context,
    private val emitter: EventEmitter
) {

    interface EventEmitter {
        fun emit(type: String, data: Map<String, Any>)
    }

    // Optional extended emitter to send typed AppEvent directly
    interface EventEmitterEx : EventEmitter {
        fun emitEvent(event: com.example.muse_app.bridge.events.AppEvent)
    }

    companion object { private const val TAG = "MuseService" }

    private lateinit var museManager: MuseManagerAndroid
    private val deviceRegistry = DeviceRegistry()
    private var isInitialized: Boolean = false
    private var isScanning: Boolean = false
    
    // Listener instances per device (for future connect/disconnect steps)
    private val connectionListeners = mutableMapOf<String, MuseConnectionListener>()
    private val errorListeners = mutableMapOf<String, MuseErrorListener>()
    private val dataListeners = mutableMapOf<String, MutableMap<com.choosemuse.libmuse.MuseDataPacketType, com.choosemuse.libmuse.MuseDataListener>>()
    
    // Battery snapshot tracking per device
    private val batterySnapshots = mutableMapOf<String, Double>()
    
    // Connection timeout tracking per device
    private val connectionTimeouts = mutableMapOf<String, java.util.Timer>()
    
    // Track app-initiated disconnections to distinguish from unexpected disconnections
    private val appInitiatedDisconnections = mutableSetOf<String>()

    fun initialize(): Boolean {
        return try {
            if (isInitialized) return true
            museManager = MuseManagerAndroid.getInstance()
            museManager.setMuseListener(museListener)
            museManager.setContext(context)
            deviceRegistry.setMuseManager(museManager)
            isInitialized = true
            true
        } catch (e: Exception) {
            MuseLogger.e("Failed to initialize Muse SDK", TAG, e)
            isInitialized = false
            false
        }
    }

    fun startScan(): Boolean {
        return try {
            if (!isInitialized) return false
            if (isScanning) return false
            museManager.startListening()
            isScanning = true
            emitScanStatus(Constants.ScanStatus.STARTED, "Device scanning started")
            true
        } catch (e: Exception) {
            MuseLogger.e("Failed to start device scan", TAG, e)
            emitError(Constants.EventTypes.SCAN_ERROR, "Failed to start device scan", e.message)
            isScanning = false
            false
        }
    }

    fun stopScan(): Boolean {
        return try {
            if (!isScanning) return false
            museManager.stopListening()
            isScanning = false
            emitScanStatus(Constants.ScanStatus.STOPPED, "Device scanning stopped")
            true
        } catch (e: Exception) {
            MuseLogger.e("Failed to stop device scan", TAG, e)
            emitError(Constants.EventTypes.SCAN_ERROR, "Failed to stop device scan", e.message)
            false
        }
    }

    fun getMuseManager(): MuseManagerAndroid = museManager

    fun dispose() {
        try {
            // Cleanup all devices
            deviceRegistry.keys().toList().forEach { id ->
                cleanupDevice(id)
            }
            if (isScanning) {
                museManager.stopListening()
                isScanning = false
            }
        } catch (e: Exception) {
            MuseLogger.e("Error during MuseService dispose", TAG, e)
        }
    }

    // --- Connection / Disconnection ---

    fun connect(deviceId: String): Boolean {
        return try {
            if (!isInitialized) return false
            val muse = deviceRegistry.getOrCreate(deviceId) ?: return false
            // If already connected, treat as success
            if (muse.connectionState == com.choosemuse.libmuse.ConnectionState.CONNECTED) return true
            registerDeviceListeners(deviceId, muse)
            muse.runAsynchronously()
            
            // Start timeout watchdog
            startConnectionTimeout(deviceId)
            true
        } catch (e: Exception) {
            MuseLogger.e("Failed to connect to device $deviceId", TAG, e)
            unregisterDeviceListeners(deviceId)
            false
        }
    }

    fun disconnect(deviceId: String? = null): Boolean {
        return try {
            val ids = if (deviceId == null) deviceRegistry.keys().toList() else listOf(deviceId)
            if (ids.isEmpty()) return false
            ids.forEach { id -> 
                // Mark as app-initiated disconnection
                appInitiatedDisconnections.add(id)
                cleanupDevice(id) 
            }
            true
        } catch (e: Exception) {
            MuseLogger.e("Failed to disconnect device(s)", TAG, e)
            false
        }
    }
    
    private fun startConnectionTimeout(deviceId: String) {
        val timer = java.util.Timer()
        connectionTimeouts[deviceId] = timer
        
        timer.schedule(object : java.util.TimerTask() {
            override fun run() {
                try {
                    MuseLogger.w("Connection timeout for device $deviceId", TAG)
                    unregisterDeviceListeners(deviceId)
                    cleanupDevice(deviceId)
                    
                    // Emit CONNECTION_ERROR with timeout details
                    emitter.emit(Constants.EventTypes.CONNECTION_ERROR, mapOf(
                        Constants.ErrorPayload.CODE to Constants.ErrorCodes.CONNECT_TIMEOUT,
                        Constants.ErrorPayload.MESSAGE to "Connection timeout for device $deviceId",
                        Constants.ErrorPayload.OPERATION to Constants.Operations.CONNECT_OPERATION,
                        Constants.ErrorPayload.DEVICE_ID to deviceId,
                        Constants.ErrorPayload.TIMESTAMP to System.currentTimeMillis()
                    ))
                } catch (e: Exception) {
                    MuseLogger.e("Error handling connection timeout for $deviceId", TAG, e)
                }
            }
        }, Constants.Connection.TIMEOUT_MS.toLong())
    }
    
    private fun cancelConnectionTimeout(deviceId: String) {
        connectionTimeouts[deviceId]?.cancel()
        connectionTimeouts.remove(deviceId)
    }

    // --- Streaming helpers (registration only; enable/disable handled by caller for now) ---
    fun registerDataListener(deviceId: String, type: com.choosemuse.libmuse.MuseDataPacketType) {
        val muse = deviceRegistry.get(deviceId) ?: return
        val map = dataListeners.getOrPut(deviceId) { mutableMapOf() }
        if (map.containsKey(type)) return
        
        val listener = DataListenerFactory.create(deviceId, type, { id, t, payload ->
            val event = AppEvent.DataPacket(deviceId = id, type = t.name, payload = payload)
            if (emitter is EventEmitterEx) (emitter as EventEmitterEx).emitEvent(event) else emitter.emit(Constants.EventTypes.DATA_PACKET, mapOf(
                "deviceId" to id, "type" to t.name, "payload" to payload, "timestamp" to System.currentTimeMillis()
            ))
        }, { deviceId -> 
            // Connection state checker - use existing connection state tracking
            deviceRegistry.get(deviceId)?.connectionState == com.choosemuse.libmuse.ConnectionState.CONNECTED
        })
        
        muse.registerDataListener(listener, type)
        map[type] = listener
    }

    fun unregisterDataListeners(deviceId: String) {
        try {
            val muse = deviceRegistry.get(deviceId) ?: return
            dataListeners[deviceId]?.forEach { (type, listener) ->
                muse.unregisterDataListener(listener, type)
            }
        } catch (e: Exception) {
            MuseLogger.e("Error unregistering data listeners for $deviceId", TAG, e)
        } finally {
            dataListeners.remove(deviceId)
        }
    }

    // --- Per-signal controls ---
    fun startEeg(deviceId: String? = null): Boolean = registerTypeForDevices(deviceId, com.choosemuse.libmuse.MuseDataPacketType.EEG)
    fun stopEeg(deviceId: String? = null): Boolean = unregisterTypeForDevices(deviceId, com.choosemuse.libmuse.MuseDataPacketType.EEG)

    fun startPpg(deviceId: String? = null): Boolean = registerTypeForDevices(deviceId, com.choosemuse.libmuse.MuseDataPacketType.PPG)
    fun stopPpg(deviceId: String? = null): Boolean = unregisterTypeForDevices(deviceId, com.choosemuse.libmuse.MuseDataPacketType.PPG)

    fun startFnir(deviceId: String? = null): Boolean = registerTypeForDevices(deviceId, com.choosemuse.libmuse.MuseDataPacketType.OPTICS)
    fun stopFnir(deviceId: String? = null): Boolean = unregisterTypeForDevices(deviceId, com.choosemuse.libmuse.MuseDataPacketType.OPTICS)

    // --- Quality measurement controls ---
    /**
     * Start EEG quality measurement for specified device(s).
     * Registers IS_GOOD packet type to monitor electrode contact quality per channel.
     * @param deviceId Specific device ID or null for all connected devices
     * @return true if registration successful for all target devices
     */
    fun startEegQuality(deviceId: String? = null): Boolean = registerTypeForDevices(deviceId, com.choosemuse.libmuse.MuseDataPacketType.IS_GOOD)
    
    /**
     * Stop EEG quality measurement for specified device(s).
     * Unregisters IS_GOOD packet type.
     * @param deviceId Specific device ID or null for all connected devices
     * @return true if unregistration successful for all target devices
     */
    fun stopEegQuality(deviceId: String? = null): Boolean = unregisterTypeForDevices(deviceId, com.choosemuse.libmuse.MuseDataPacketType.IS_GOOD)

    /**
     * Start PPG quality measurement for specified device(s).
     * Registers both IS_PPG_GOOD and IS_HEART_GOOD packet types for comprehensive PPG monitoring.
     * @param deviceId Specific device ID or null for all connected devices
     * @return true if registration successful for all target devices
     */
    fun startPpgQuality(deviceId: String? = null): Boolean {
        // Register both PPG quality and heart quality for comprehensive PPG monitoring
        val ppgGood = registerTypeForDevices(deviceId, com.choosemuse.libmuse.MuseDataPacketType.IS_PPG_GOOD)
        val heartGood = registerTypeForDevices(deviceId, com.choosemuse.libmuse.MuseDataPacketType.IS_HEART_GOOD)
        return ppgGood && heartGood
    }
    
    /**
     * Stop PPG quality measurement for specified device(s).
     * Unregisters both IS_PPG_GOOD and IS_HEART_GOOD packet types.
     * @param deviceId Specific device ID or null for all connected devices
     * @return true if unregistration successful for all target devices
     */
    fun stopPpgQuality(deviceId: String? = null): Boolean {
        // Unregister both PPG quality and heart quality
        val ppgGood = unregisterTypeForDevices(deviceId, com.choosemuse.libmuse.MuseDataPacketType.IS_PPG_GOOD)
        val heartGood = unregisterTypeForDevices(deviceId, com.choosemuse.libmuse.MuseDataPacketType.IS_HEART_GOOD)
        return ppgGood && heartGood
    }

    /**
     * Start fNIRS quality measurement for specified device(s).
     * Note: Currently registers ARTIFACTS packet type (headbandOn status) as the primary quality indicator.
     * The LibMuse SDK does not provide explicit "optics quality" packets for fNIRS.
     * Future enhancement: May derive quality metrics from signal characteristics.
     * @param deviceId Specific device ID or null for all connected devices
     * @return true if registration successful for all target devices
     */
    fun startFnirQuality(deviceId: String? = null): Boolean = registerTypeForDevices(deviceId, com.choosemuse.libmuse.MuseDataPacketType.ARTIFACTS)
    
    /**
     * Stop fNIRS quality measurement for specified device(s).
     * Unregisters ARTIFACTS packet type.
     * @param deviceId Specific device ID or null for all connected devices
     * @return true if unregistration successful for all target devices
     */
    fun stopFnirQuality(deviceId: String? = null): Boolean = unregisterTypeForDevices(deviceId, com.choosemuse.libmuse.MuseDataPacketType.ARTIFACTS)

    /**
     * Start artifacts detection for specified device(s).
     * Registers ARTIFACTS packet type to monitor headbandOn, blink, and jawClench events.
     * Can be used independently of fNIRS quality measurement.
     * @param deviceId Specific device ID or null for all connected devices
     * @return true if registration successful for all target devices
     */
    fun startArtifacts(deviceId: String? = null): Boolean = registerTypeForDevices(deviceId, com.choosemuse.libmuse.MuseDataPacketType.ARTIFACTS)
    
    /**
     * Stop artifacts detection for specified device(s).
     * Unregisters ARTIFACTS packet type.
     * @param deviceId Specific device ID or null for all connected devices
     * @return true if unregistration successful for all target devices
     */
    fun stopArtifacts(deviceId: String? = null): Boolean = unregisterTypeForDevices(deviceId, com.choosemuse.libmuse.MuseDataPacketType.ARTIFACTS)

    private fun registerTypeForDevices(deviceId: String?, type: com.choosemuse.libmuse.MuseDataPacketType): Boolean {
        return try {
            val ids = if (deviceId == null) {
                // all connected devices
                deviceRegistry.keys().filter { id ->
                    deviceRegistry.get(id)?.connectionState == com.choosemuse.libmuse.ConnectionState.CONNECTED
                }
            } else listOf(deviceId)
            if (ids.isEmpty()) return false
            ids.all { id ->
                val muse = deviceRegistry.get(id) ?: return@all false
                val map = dataListeners.getOrPut(id) { mutableMapOf() }
                if (!map.containsKey(type)) {
                    val listener = DataListenerFactory.create(id, type, { devId, t, payload ->
                        val event = AppEvent.DataPacket(deviceId = devId, type = t.name, payload = payload)
                        if (emitter is EventEmitterEx) (emitter as EventEmitterEx).emitEvent(event) else emitter.emit(Constants.EventTypes.DATA_PACKET, mapOf(
                            "deviceId" to devId, "type" to t.name, "payload" to payload, "timestamp" to System.currentTimeMillis()
                        ))
                    }, { deviceId -> 
                        // Connection state checker
                        deviceRegistry.get(deviceId)?.connectionState == com.choosemuse.libmuse.ConnectionState.CONNECTED
                    })
                    muse.registerDataListener(listener, type)
                    map[type] = listener
                }
                true
            }
        } catch (e: Exception) {
            MuseLogger.e("Error registering type $type for device(s) ${deviceId ?: "ALL"}", TAG, e)
            false
        }
    }

    private fun unregisterTypeForDevices(deviceId: String?, type: com.choosemuse.libmuse.MuseDataPacketType): Boolean {
        return try {
            val ids = if (deviceId == null) deviceRegistry.keys().toList() else listOf(deviceId)
            if (ids.isEmpty()) return false
            ids.all { id -> unregisterType(id, type) }
        } catch (e: Exception) {
            MuseLogger.e("Error unregistering type $type for device(s) ${deviceId ?: "ALL"}", TAG, e)
            false
        }
    }

    private fun unregisterType(deviceId: String, type: com.choosemuse.libmuse.MuseDataPacketType): Boolean {
        return try {
            val muse = deviceRegistry.get(deviceId) ?: return false
            val map = dataListeners[deviceId] ?: return false
            val listener = map[type] ?: return false
            muse.unregisterDataListener(listener, type)
            map.remove(type)
            if (map.isEmpty()) dataListeners.remove(deviceId)
            true
        } catch (e: Exception) {
            MuseLogger.e("Error unregistering listener for $type on $deviceId", TAG, e)
            false
        }
    }

    private fun registerDeviceListeners(deviceId: String, muse: Muse) {
        try {
            val connectionListener = object : MuseConnectionListener() {
                override fun receiveMuseConnectionPacket(packet: com.choosemuse.libmuse.MuseConnectionPacket?, m: Muse?) {
                    try {
                        if (m != null) {
                            val info = DeviceInfoMapper.build(m)
                            emitter.emit(Constants.EventTypes.CONNECTION_STATUS, info)
                            MuseLogger.d("Connection status event sent: ${m.connectionState} for ${m.macAddress}", TAG)
                            
                            // Cancel timeout if connection is established
                            if (m.connectionState == com.choosemuse.libmuse.ConnectionState.CONNECTED) {
                                cancelConnectionTimeout(deviceId)
                            }
                            
                            // Detect unexpected disconnections
                            if (m.connectionState == com.choosemuse.libmuse.ConnectionState.DISCONNECTED && 
                                !appInitiatedDisconnections.contains(deviceId)) {
                                
                                // Emit CONNECTION_ERROR for unexpected disconnection
                                emitter.emit(Constants.EventTypes.CONNECTION_ERROR, mapOf(
                                    Constants.ErrorPayload.CODE to Constants.ErrorCodes.CONNECT_FAILURE,
                                    Constants.ErrorPayload.MESSAGE to "Unexpected disconnection from device $deviceId",
                                    Constants.ErrorPayload.OPERATION to Constants.Operations.CONNECT_OPERATION,
                                    Constants.ErrorPayload.DEVICE_ID to deviceId,
                                    Constants.ErrorPayload.DETAILS to "Device disconnected unexpectedly",
                                    Constants.ErrorPayload.TIMESTAMP to System.currentTimeMillis()
                                ))
                                
                                MuseLogger.w("Unexpected disconnection detected for device $deviceId", TAG)
                            }
                        }
                    } catch (e: Exception) {
                        MuseLogger.e("Error processing connection packet for $deviceId", TAG, e)
                        emitter.emit(Constants.EventTypes.CONNECTION_ERROR, mapOf(
                            Constants.ErrorPayload.CODE to Constants.ErrorCodes.CONNECT_FAILURE,
                            Constants.ErrorPayload.MESSAGE to (e.message ?: "unknown"),
                            Constants.ErrorPayload.OPERATION to Constants.Operations.CONNECT_OPERATION,
                            Constants.ErrorPayload.DEVICE_ID to deviceId,
                            Constants.ErrorPayload.TIMESTAMP to System.currentTimeMillis()
                        ))
                    }
                }
            }
            val errorListener = object : MuseErrorListener() {
                override fun receiveError(error: com.choosemuse.libmuse.Error, m: Muse) {
                    try {
                        // Map SDK Error to meaningful code, fallback to DEVICE_ERROR_GENERIC
                        val errorCode = when (error.type.toString()) {
                            "INVALID_ARGUMENT" -> "INVALID_ARGUMENT"
                            "PERMISSION_DENIED" -> "PERMISSION_DENIED"
                            "CONNECTION_ERROR" -> "CONNECTION_ERROR"
                            "STREAMING_ERROR" -> "STREAMING_ERROR"
                            else -> "DEVICE_ERROR_GENERIC"
                        }
                        
                        // Emit DEVICE_ERROR with canonical payload shape
                        emitter.emit(Constants.EventTypes.DEVICE_ERROR, mapOf(
                            Constants.ErrorPayload.CODE to errorCode,
                            Constants.ErrorPayload.MESSAGE to "Device error: ${error.info}",
                            Constants.ErrorPayload.OPERATION to Constants.Operations.DEVICE_OPERATION,
                            Constants.ErrorPayload.DEVICE_ID to deviceId,
                            Constants.ErrorPayload.DETAILS to error.info,
                            Constants.ErrorPayload.TIMESTAMP to System.currentTimeMillis()
                        ))
                    } catch (e: Exception) {
                        MuseLogger.e("Error processing device error for $deviceId", TAG, e)
                    }
                }
            }
            connectionListeners[deviceId] = connectionListener
            errorListeners[deviceId] = errorListener
            muse.registerConnectionListener(connectionListener)
            muse.registerErrorListener(errorListener)
            
            // Register battery listener to track battery percentage
            val batteryListener = DataListenerFactory.create(deviceId, com.choosemuse.libmuse.MuseDataPacketType.BATTERY, { _, _, payload ->
                try {
                    val batteryLevel = payload["battery_level"] as? Double
                    if (batteryLevel != null) {
                        batterySnapshots[deviceId] = batteryLevel
                        MuseLogger.d("Updated battery snapshot for $deviceId: $batteryLevel%", TAG)
                    }
                } catch (e: Exception) {
                    MuseLogger.e("Error processing battery data for $deviceId", TAG, e)
                }
            }, { deviceId -> 
                // Connection state checker
                deviceRegistry.get(deviceId)?.connectionState == com.choosemuse.libmuse.ConnectionState.CONNECTED
            })
            muse.registerDataListener(batteryListener, com.choosemuse.libmuse.MuseDataPacketType.BATTERY)
        } catch (e: Exception) {
            MuseLogger.e("Error registering listeners for $deviceId", TAG, e)
            unregisterDeviceListeners(deviceId)
        }
    }

    private fun unregisterDeviceListeners(deviceId: String) {
        try {
            deviceRegistry.get(deviceId)?.unregisterAllListeners()
        } catch (e: Exception) {
            MuseLogger.e("Error unregistering listeners on muse for $deviceId", TAG, e)
        } finally {
            connectionListeners.remove(deviceId)
            errorListeners.remove(deviceId)
            dataListeners.remove(deviceId)
        }
    }

    private fun cleanupDevice(deviceId: String) {
        try {
            // Cancel any pending connection timeout
            cancelConnectionTimeout(deviceId)
            
            val muse = deviceRegistry.get(deviceId)
            if (muse != null) {
                // Emit DISCONNECTED state
                val info = DeviceInfoMapper.build(muse).toMutableMap()
                info["connectionState"] = Constants.ConnectionStates.DISCONNECTED
                emitter.emit(Constants.EventTypes.CONNECTION_STATUS, info)
                unregisterDataListeners(deviceId)
                unregisterDeviceListeners(deviceId)
                if (muse.connectionState == com.choosemuse.libmuse.ConnectionState.CONNECTED) {
                    muse.disconnect()
                }
                deviceRegistry.remove(deviceId)
                MuseLogger.d("Cleaned up device $deviceId", TAG)
            } else {
                // Emit unknown device disconnect to unblock UI
                emitter.emit(Constants.EventTypes.CONNECTION_STATUS, mapOf(
                    "id" to deviceId,
                    "name" to Constants.Defaults.UNKNOWN,
                    "address" to deviceId,
                    "connectionState" to Constants.ConnectionStates.DISCONNECTED,
                    "model" to Constants.Defaults.UNKNOWN,
                    "firmwareVersion" to Constants.Defaults.UNKNOWN
                ))
            }
            
            // Clean up tracking sets
            appInitiatedDisconnections.remove(deviceId)
        } catch (e: Exception) {
            MuseLogger.e("Error cleaning up device $deviceId", TAG, e)
        }
    }

    private fun emitScanStatus(status: String, message: String) {
        // prefer AppEvent path; adapter in MainActivity bridges to bridge.emit(AppEvent)
        if (emitter is EventEmitterEx) {
            (emitter as EventEmitterEx).emitEvent(AppEvent.ScanStatus(status = status, message = message))
        } else {
            emitter.emit(Constants.EventTypes.SCAN_STATUS, mapOf(
                "status" to status,
                "timestamp" to System.currentTimeMillis(),
                "message" to message
            ))
        }
    }

    private fun emitDiscovery(devices: List<Map<String, Any>>) {
        emitter.emit(Constants.EventTypes.DEVICE_DISCOVERY, mapOf(
            "devices" to devices,
            "totalCount" to devices.size,
            "timestamp" to System.currentTimeMillis(),
            "scanActive" to isScanning
        ))
    }

    private fun emitError(type: String, error: String, details: String?) {
        val errorData = mutableMapOf<String, Any>(
            Constants.ErrorPayload.CODE to error,
            Constants.ErrorPayload.MESSAGE to error,
            Constants.ErrorPayload.OPERATION to when (type) {
                Constants.EventTypes.SCAN_ERROR -> Constants.Operations.SCAN_OPERATION
                Constants.EventTypes.CONNECTION_ERROR -> Constants.Operations.CONNECT_OPERATION
                Constants.EventTypes.DISCOVERY_ERROR -> Constants.Operations.DISCOVERY_OPERATION
                Constants.EventTypes.DEVICE_ERROR -> Constants.Operations.DEVICE_OPERATION
                else -> Constants.Operations.UNKNOWN_OPERATION
            },
            Constants.ErrorPayload.TIMESTAMP to System.currentTimeMillis()
        )
        details?.let { errorData[Constants.ErrorPayload.DETAILS] = it }
        emitter.emit(type, errorData)
    }

    private val museListener = object : MuseListener() {
        override fun museListChanged() {
            try {
                val devices = museManager.getMuses()
                val deviceList = devices.map { muse -> DeviceInfoMapper.build(muse, includeExtendedInfo = true) }
                if (emitter is EventEmitterEx) {
                    (emitter as EventEmitterEx).emitEvent(
                        AppEvent.DeviceDiscovery(
                            devices = deviceList,
                            totalCount = deviceList.size,
                            scanActive = isScanning
                        )
                    )
                } else {
                    emitDiscovery(deviceList)
                }
                MuseLogger.d("Device discovery event sent: ${deviceList.size} devices found", TAG)
            } catch (e: Exception) {
                MuseLogger.e("Error processing device discovery", TAG, e)
                emitError(Constants.EventTypes.DISCOVERY_ERROR, "Failed to process device discovery", e.message)
            }
        }
    }

    // DeviceInfoMapper now provides the mapping

    /**
     * Get comprehensive device information for a specific device
     */
    fun getDeviceInfo(deviceId: String?): Map<String, Any>? {
        return try {
            if (deviceId == null) {
                // Return first available device if no specific ID
                val devices = deviceRegistry.keys()
                if (devices.isNotEmpty()) {
                    val firstDeviceId = devices.first()
                    val firstDevice = deviceRegistry.get(firstDeviceId)
                    firstDevice?.let { 
                        val batterySnapshot = batterySnapshots[firstDeviceId]
                        DeviceInfoMapper.buildComprehensive(it, batterySnapshot)
                    }
                } else null
            } else {
                val muse = deviceRegistry.get(deviceId)
                muse?.let { 
                    val batterySnapshot = batterySnapshots[deviceId]
                    DeviceInfoMapper.buildComprehensive(it, batterySnapshot)
                }
            }
        } catch (e: Exception) {
            MuseLogger.e("Error getting device info for $deviceId", TAG, e)
            null
        }
    }

    /**
     * Get comprehensive device information for all available devices
     */
    fun getAllDeviceInfo(): List<Map<String, Any>> {
        return try {
            deviceRegistry.keys().mapNotNull { deviceId ->
                val muse = deviceRegistry.get(deviceId)
                muse?.let { 
                    val batterySnapshot = batterySnapshots[deviceId]
                    DeviceInfoMapper.buildComprehensive(it, batterySnapshot)
                }
            }
        } catch (e: Exception) {
            MuseLogger.e("Error getting all device info", TAG, e)
            emptyList()
        }
    }

    /**
     * Get device model from Muse configuration
     */
    fun getModel(deviceId: String?): String? {
        return try {
            // Step 1: Early null check
            if (deviceId == null) {
                MuseLogger.w("Device ID is null in getModel", TAG)
                return null
            }            
            // Step 2: At this point, Kotlin knows deviceId is NOT null
            val muse = deviceRegistry.get(deviceId)  // deviceId is now treated as String, not String?
            muse?.museConfiguration?.model?.toString()
        } catch (e: Exception) {
            MuseLogger.e("Error getting model for device $deviceId", TAG, e)
            null
        }
    }

    /**
     * Get current preset for a device
     */
    fun getCurrentPreset(deviceId: String?): String? {
        return try {
            if (deviceId == null) {
                MuseLogger.w("Device ID is null in getCurrentPreset", TAG)
                return null
            }
            
            val muse = deviceRegistry.get(deviceId)
            muse?.museConfiguration?.preset?.name
        } catch (e: Exception) {
            MuseLogger.e("Error getting current preset for device $deviceId", TAG, e)
            null
        }
    }

    /**
     * Get supported presets for a device based on its model
     */
    fun getSupportedPresets(deviceId: String?): List<Map<String, Any>> {
        return try {
            if (deviceId == null) {
                MuseLogger.w("Device ID is null in getSupportedPresets", TAG)
                return emptyList()
            }
            
            val model = getModel(deviceId)
            if (model == null) {
                MuseLogger.w("Could not determine model for device $deviceId", TAG)
                return emptyList()
            }
            
            val presets = com.example.muse_app.config.PresetsConfig.getPresetsForModel(model)
            presets.map { preset ->
                mapOf(
                    "name" to preset.name,
                    "description" to preset.description,
                    "supportsEeg" to preset.supportsEeg,
                    "supportsPpg" to preset.supportsPpg,
                    "supportsOptics" to preset.supportsOptics,
                    "supportsThermistor" to preset.supportsThermistor
                )
            }
        } catch (e: Exception) {
            MuseLogger.e("Error getting supported presets for device $deviceId", TAG, e)
            emptyList()
        }
    }

    /**
     * Set preset for a device
     */
    fun setPreset(deviceId: String?, presetName: String?): Boolean {
        return try {     
            if (deviceId == null) {
                MuseLogger.w("Device ID is null in setPreset", TAG)
                return false
            }

            if (presetName == null) {
                MuseLogger.w("Preset name is null for device $deviceId", TAG)
                return false
            }
            
            val muse = deviceRegistry.get(deviceId)
            if (muse == null) {
                MuseLogger.w("Device not found: $deviceId", TAG)
                return false
            }
            
            val presetInfo = com.example.muse_app.config.PresetsConfig.getPresetInfoByName(presetName)
            if (presetInfo == null) {
                MuseLogger.w("Preset not found: $presetName", TAG)
                return false
            }
            
            muse.setPreset(presetInfo.preset)
            MuseLogger.d("Successfully set preset $presetName for device $deviceId", TAG)
            true
        } catch (e: Exception) {
            MuseLogger.e("Error setting preset $presetName for device $deviceId", TAG, e)
            false
        }
    }
}


