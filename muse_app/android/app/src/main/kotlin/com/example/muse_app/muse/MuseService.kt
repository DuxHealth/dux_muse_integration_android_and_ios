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

/**
 * Core service class for managing Muse device connections, data streaming, and device operations.
 * Handles device discovery, connection lifecycle, data listener registration, and quality monitoring.
 * Gets an EventEmitter object (dependency injection design pattern), for example a FlutterBridge.
 * 
 * @property context The Android context for SDK operations
 * @property emitter The event emitter for sending events to Flutter
 */
class MuseService(
    private val context: Context,
    private val emitter: EventEmitter
) {

    /**
     * Interface for emitting events to Flutter.
     * Provides a contract for sending events with type and data payload.
     */
    interface EventEmitter {
        /**
         * Emits an event with the specified type and data.
         * 
         * @param type The event type identifier
         * @param data The event data payload
         */
        fun emit(type: String, data: Map<String, Any>)
    }

    /**
     * Extended event emitter interface for sending typed AppEvent objects directly.
     * Provides type-safe event emission with structured AppEvent objects.
     */
    interface EventEmitterEx : EventEmitter {
        /**
         * Emits a typed AppEvent object directly.
         * 
         * @param event The AppEvent to emit
         */
        fun emitEvent(event: com.example.muse_app.bridge.events.AppEvent)
    }

    companion object { 
        /** Tag for logging */
        private const val TAG = "MuseService" 
    }

    /** The Muse SDK manager instance */
    private lateinit var museManager: MuseManagerAndroid
    /** Registry for managing device instances */
    private val deviceRegistry = DeviceRegistry()
    /** Whether the Muse SDK has been initialized */
    private var isInitialized: Boolean = false
    /** Whether device scanning is currently active */
    private var isScanning: Boolean = false
    
    /** Map of device IDs to their connection listeners */
    private val connectionListeners = mutableMapOf<String, MuseConnectionListener>()
    /** Map of device IDs to their error listeners */
    private val errorListeners = mutableMapOf<String, MuseErrorListener>()
    /** Map of device IDs to their data listeners by packet type */
    private val dataListeners = mutableMapOf<String, MutableMap<com.choosemuse.libmuse.MuseDataPacketType, com.choosemuse.libmuse.MuseDataListener>>()
    
    /** Map of device IDs to their last known battery levels */
    private val batterySnapshots = mutableMapOf<String, Double>()
    
    /** Map of device IDs to their connection timeout timers */
    private val connectionTimeouts = mutableMapOf<String, java.util.Timer>()
    
    /** Set of device IDs that were disconnected by the app (not unexpected disconnections) */
    private val appInitiatedDisconnections = mutableSetOf<String>()

    /**
     * Initializes the Muse SDK and sets up the MuseManager instance.
     * Must be called before any other operations can be performed.
     * 
     * @return true if initialization successful, false otherwise
     */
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

    /**
     * Starts scanning for available Muse devices in the vicinity.
     * Begins listening for device advertisements and discovery events.
     * 
     * @return true if scanning started successfully, false otherwise
     */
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

    /**
     * Stops the device scanning process.
     * Ceases listening for device advertisements and discovery events.
     * 
     * @return true if scanning stopped successfully, false otherwise
     */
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

    /**
     * Returns the MuseManager instance for direct SDK access.
     * @return MuseManagerAndroid instance
     */
    fun getMuseManager(): MuseManagerAndroid = museManager

    /**
     * Performs cleanup of all resources and disconnects all devices.
     * Should be called when the service is no longer needed.
     */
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

    /**
     * Attempts to connect to a specific Muse device by its ID.
     * Registers listeners and starts the connection process asynchronously.
     * 
     * @param deviceId The unique identifier of the device to connect to
     * @return true if connection process started successfully, false otherwise
     */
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

    /**
     * Disconnects from one or all connected devices.
     * Marks disconnections as app-initiated to distinguish from unexpected disconnections.
     * 
     * @param deviceId Specific device ID to disconnect, or null to disconnect all devices
     * @return true if disconnection process started successfully, false otherwise
     */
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
    
    /**
     * Starts a connection timeout watchdog for a specific device.
     * If connection is not established within the timeout period, the device is cleaned up.
     * @param deviceId The device ID to monitor for connection timeout
     */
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
    
    /**
     * Cancels the connection timeout for a specific device.
     * Called when connection is successfully established.
     * @param deviceId The device ID to cancel timeout for
     */
    private fun cancelConnectionTimeout(deviceId: String) {
        connectionTimeouts[deviceId]?.cancel()
        connectionTimeouts.remove(deviceId)
    }

    // --- Streaming helpers (registration only; enable/disable handled by caller for now) ---
    
    /**
     * Registers a data listener for a specific data packet type on a device.
     * Creates and registers the listener with the Muse device for real-time data streaming.
     * 
     * @param deviceId The device ID to register the listener on
     * @param type The type of data packet to listen for
     */
    fun registerDataListener(deviceId: String, type: com.choosemuse.libmuse.MuseDataPacketType) {
        val muse = deviceRegistry.get(deviceId) ?: return
        val map = dataListeners.getOrPut(deviceId) { mutableMapOf() }
        if (map.containsKey(type)) return
        
        val listener = DataListenerFactory.create(deviceId, type, { id, t, payload ->
            val event = AppEvent.DataPacket(deviceId = id, type = t.name, payload = payload)
            if (emitter is EventEmitterEx) (emitter as EventEmitterEx).emitEvent(event) else emitter.emit(Constants.EventTypes.DATA_PACKET, mapOf(
                "deviceId" to id, "type" to t.name, "payload" to payload, "app_timestamp" to System.currentTimeMillis()
            ))
        }, { deviceId -> 
            // Connection state checker - use existing connection state tracking
            deviceRegistry.get(deviceId)?.connectionState == com.choosemuse.libmuse.ConnectionState.CONNECTED
        })
        
        muse.registerDataListener(listener, type)
        map[type] = listener
    }

    /**
     * Unregisters all data listeners for a specific device.
     * Cleans up all registered data listeners and removes them from tracking.
     * 
     * @param deviceId The device ID to unregister listeners from
     */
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
    
    /**
     * Starts EEG data streaming for specified device(s).
     * 
     * @param deviceId Specific device ID or null for all connected devices
     * @return true if EEG streaming started successfully for all target devices
     */
    fun startEeg(deviceId: String? = null): Boolean = registerTypeForDevices(deviceId, com.choosemuse.libmuse.MuseDataPacketType.EEG)
    
    /**
     * Stops EEG data streaming for specified device(s).
     * 
     * @param deviceId Specific device ID or null for all connected devices
     * @return true if EEG streaming stopped successfully for all target devices
     */
    fun stopEeg(deviceId: String? = null): Boolean = unregisterTypeForDevices(deviceId, com.choosemuse.libmuse.MuseDataPacketType.EEG)

    /**
     * Starts PPG data streaming for specified device(s).
     * 
     * @param deviceId Specific device ID or null for all connected devices
     * @return true if PPG streaming started successfully for all target devices
     */
    fun startPpg(deviceId: String? = null): Boolean = registerTypeForDevices(deviceId, com.choosemuse.libmuse.MuseDataPacketType.PPG)
    
    /**
     * Stops PPG data streaming for specified device(s).
     * 
     * @param deviceId Specific device ID or null for all connected devices
     * @return true if PPG streaming stopped successfully for all target devices
     */
    fun stopPpg(deviceId: String? = null): Boolean = unregisterTypeForDevices(deviceId, com.choosemuse.libmuse.MuseDataPacketType.PPG)

    /**
     * Starts fNIRS data streaming for specified device(s).
     * 
     * @param deviceId Specific device ID or null for all connected devices
     * @return true if fNIRS streaming started successfully for all target devices
     */
    fun startFnir(deviceId: String? = null): Boolean = registerTypeForDevices(deviceId, com.choosemuse.libmuse.MuseDataPacketType.OPTICS)
    
    /**
     * Stops fNIRS data streaming for specified device(s).
     * 
     * @param deviceId Specific device ID or null for all connected devices
     * @return true if fNIRS streaming stopped successfully for all target devices
     */
    fun stopFnir(deviceId: String? = null): Boolean = unregisterTypeForDevices(deviceId, com.choosemuse.libmuse.MuseDataPacketType.OPTICS)

    // --- QUANTIZATION controls ---
    /**
     * Starts QUANTIZATION data streaming for specified device(s).
     * 
     * @param deviceId Specific device ID or null for all connected devices
     * @return true if QUANTIZATION streaming started successfully for all target devices
     */
    fun startQuantization(deviceId: String? = null): Boolean = registerTypeForDevices(deviceId, com.choosemuse.libmuse.MuseDataPacketType.QUANTIZATION)
    
    /**
     * Stops QUANTIZATION data streaming for specified device(s).
     * 
     * @param deviceId Specific device ID or null for all connected devices
     * @return true if QUANTIZATION streaming stopped successfully for all target devices
     */
    fun stopQuantization(deviceId: String? = null): Boolean = unregisterTypeForDevices(deviceId, com.choosemuse.libmuse.MuseDataPacketType.QUANTIZATION)

    // --- Quality measurement controls ---
    /**
     * Start EEG quality measurement for specified device(s).
     * Registers IS_GOOD packet type to monitor electrode contact quality per channel.
     * 
     * @param deviceId Specific device ID or null for all connected devices
     * @return true if registration successful for all target devices
     */
    fun startEegQuality(deviceId: String? = null): Boolean = registerTypeForDevices(deviceId, com.choosemuse.libmuse.MuseDataPacketType.IS_GOOD)
    
    /**
     * Stop EEG quality measurement for specified device(s).
     * Unregisters IS_GOOD packet type.
     * 
     * @param deviceId Specific device ID or null for all connected devices
     * @return true if unregistration successful for all target devices
     */
    fun stopEegQuality(deviceId: String? = null): Boolean = unregisterTypeForDevices(deviceId, com.choosemuse.libmuse.MuseDataPacketType.IS_GOOD)

    /**
     * Start PPG quality measurement for specified device(s).
     * Registers both IS_PPG_GOOD and IS_HEART_GOOD packet types for comprehensive PPG monitoring.
     * 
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
     * 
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
     * 
     * @param deviceId Specific device ID or null for all connected devices
     * @return true if registration successful for all target devices
     */
    fun startFnirQuality(deviceId: String? = null): Boolean = registerTypeForDevices(deviceId, com.choosemuse.libmuse.MuseDataPacketType.ARTIFACTS)
    
    /**
     * Stop fNIRS quality measurement for specified device(s).
     * Unregisters ARTIFACTS packet type.
     * 
     * @param deviceId Specific device ID or null for all connected devices
     * @return true if unregistration successful for all target devices
     */
    fun stopFnirQuality(deviceId: String? = null): Boolean = unregisterTypeForDevices(deviceId, com.choosemuse.libmuse.MuseDataPacketType.ARTIFACTS)

    /**
     * Start artifacts detection for specified device(s).
     * Registers ARTIFACTS packet type to monitor headbandOn, blink, and jawClench events.
     * Can be used independently of fNIRS quality measurement.
     * 
     * @param deviceId Specific device ID or null for all connected devices
     * @return true if registration successful for all target devices
     */
    fun startArtifacts(deviceId: String? = null): Boolean = registerTypeForDevices(deviceId, com.choosemuse.libmuse.MuseDataPacketType.ARTIFACTS)
    
    /**
     * Stop artifacts detection for specified device(s).
     * Unregisters ARTIFACTS packet type.
     * 
     * @param deviceId Specific device ID or null for all connected devices
     * @return true if unregistration successful for all target devices
     */
    fun stopArtifacts(deviceId: String? = null): Boolean = unregisterTypeForDevices(deviceId, com.choosemuse.libmuse.MuseDataPacketType.ARTIFACTS)

    // --- HSI Precision controls ---
    /**
     * Start HSI precision measurement for specified device(s).
     * Registers HSI_PRECISION packet type to monitor headband fit quality per channel.
     * 
     * @param deviceId Specific device ID or null for all connected devices
     * @return true if registration successful for all target devices
     */
    fun startHsiPrecision(deviceId: String? = null): Boolean = registerTypeForDevices(deviceId, com.choosemuse.libmuse.MuseDataPacketType.HSI_PRECISION)
    
    /**
     * Stop HSI precision measurement for specified device(s).
     * Unregisters HSI_PRECISION packet type.
     * 
     * @param deviceId Specific device ID or null for all connected devices
     * @return true if unregistration successful for all target devices
     */
    fun stopHsiPrecision(deviceId: String? = null): Boolean = unregisterTypeForDevices(deviceId, com.choosemuse.libmuse.MuseDataPacketType.HSI_PRECISION)

    // --- Band Powers controls ---
    /**
     * Start band powers measurement for specified device(s).
     * Registers all 15 band power packet types (ALPHA/BETA/DELTA/GAMMA/THETA × ABSOLUTE/RELATIVE/SCORE).
     * 
     * @param deviceId Specific device ID or null for all connected devices
     * @return true if registration successful for all target devices
     */
    fun startBandPowers(deviceId: String? = null): Boolean {
        val types = listOf(
            com.choosemuse.libmuse.MuseDataPacketType.ALPHA_ABSOLUTE, com.choosemuse.libmuse.MuseDataPacketType.ALPHA_RELATIVE, com.choosemuse.libmuse.MuseDataPacketType.ALPHA_SCORE,
            com.choosemuse.libmuse.MuseDataPacketType.BETA_ABSOLUTE, com.choosemuse.libmuse.MuseDataPacketType.BETA_RELATIVE, com.choosemuse.libmuse.MuseDataPacketType.BETA_SCORE,
            com.choosemuse.libmuse.MuseDataPacketType.DELTA_ABSOLUTE, com.choosemuse.libmuse.MuseDataPacketType.DELTA_RELATIVE, com.choosemuse.libmuse.MuseDataPacketType.DELTA_SCORE,
            com.choosemuse.libmuse.MuseDataPacketType.GAMMA_ABSOLUTE, com.choosemuse.libmuse.MuseDataPacketType.GAMMA_RELATIVE, com.choosemuse.libmuse.MuseDataPacketType.GAMMA_SCORE,
            com.choosemuse.libmuse.MuseDataPacketType.THETA_ABSOLUTE, com.choosemuse.libmuse.MuseDataPacketType.THETA_RELATIVE, com.choosemuse.libmuse.MuseDataPacketType.THETA_SCORE
        )
        return types.all { registerTypeForDevices(deviceId, it) }
    }
    
    /**
     * Stop band powers measurement for specified device(s).
     * Unregisters all 15 band power packet types.
     * 
     * @param deviceId Specific device ID or null for all connected devices
     * @return true if unregistration successful for all target devices
     */
    fun stopBandPowers(deviceId: String? = null): Boolean {
        val types = listOf(
            com.choosemuse.libmuse.MuseDataPacketType.ALPHA_ABSOLUTE, com.choosemuse.libmuse.MuseDataPacketType.ALPHA_RELATIVE, com.choosemuse.libmuse.MuseDataPacketType.ALPHA_SCORE,
            com.choosemuse.libmuse.MuseDataPacketType.BETA_ABSOLUTE, com.choosemuse.libmuse.MuseDataPacketType.BETA_RELATIVE, com.choosemuse.libmuse.MuseDataPacketType.BETA_SCORE,
            com.choosemuse.libmuse.MuseDataPacketType.DELTA_ABSOLUTE, com.choosemuse.libmuse.MuseDataPacketType.DELTA_RELATIVE, com.choosemuse.libmuse.MuseDataPacketType.DELTA_SCORE,
            com.choosemuse.libmuse.MuseDataPacketType.GAMMA_ABSOLUTE, com.choosemuse.libmuse.MuseDataPacketType.GAMMA_RELATIVE, com.choosemuse.libmuse.MuseDataPacketType.GAMMA_SCORE,
            com.choosemuse.libmuse.MuseDataPacketType.THETA_ABSOLUTE, com.choosemuse.libmuse.MuseDataPacketType.THETA_RELATIVE, com.choosemuse.libmuse.MuseDataPacketType.THETA_SCORE
        )
        return types.all { unregisterTypeForDevices(deviceId, it) }
    }

    // --- Other EEG-Derived controls ---
    /**
     * Start other EEG-derived measurements for specified device(s).
     * Registers NOTCH_FILTERED_EEG, VARIANCE_EEG, and VARIANCE_NOTCH_FILTERED_EEG packet types.
     * @param deviceId Specific device ID or null for all connected devices
     * @return true if registration successful for all target devices
     */
    fun startEegDerived(deviceId: String? = null): Boolean {
        val types = listOf(
            com.choosemuse.libmuse.MuseDataPacketType.NOTCH_FILTERED_EEG,
            com.choosemuse.libmuse.MuseDataPacketType.VARIANCE_EEG,
            com.choosemuse.libmuse.MuseDataPacketType.VARIANCE_NOTCH_FILTERED_EEG
        )
        return types.all { registerTypeForDevices(deviceId, it) }
    }
    
    /**
     * Stop other EEG-derived measurements for specified device(s).
     * Unregisters NOTCH_FILTERED_EEG, VARIANCE_EEG, and VARIANCE_NOTCH_FILTERED_EEG packet types.
     * @param deviceId Specific device ID or null for all connected devices
     * @return true if unregistration successful for all target devices
     */
    fun stopEegDerived(deviceId: String? = null): Boolean {
        val types = listOf(
            com.choosemuse.libmuse.MuseDataPacketType.NOTCH_FILTERED_EEG,
            com.choosemuse.libmuse.MuseDataPacketType.VARIANCE_EEG,
            com.choosemuse.libmuse.MuseDataPacketType.VARIANCE_NOTCH_FILTERED_EEG
        )
        return types.all { unregisterTypeForDevices(deviceId, it) }
    }

    /**
     * Registers a data packet type listener for one or more devices.
     * Creates and registers the appropriate data listener for the specified packet type.
     * 
     * @param deviceId Specific device ID or null for all connected devices
     * @param type The data packet type to register
     * @return true if registration successful for all target devices
     */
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
                            "deviceId" to devId, "type" to t.name, "payload" to payload, "app_timestamp" to System.currentTimeMillis()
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

    /**
     * Unregisters a data packet type listener for one or more devices.
     * Removes the specified data packet type listener from all target devices.
     * 
     * @param deviceId Specific device ID or null for all devices
     * @param type The data packet type to unregister
     * @return true if unregistration successful for all target devices
     */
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

    /**
     * Unregisters a specific data packet type listener from a single device.
     * Removes the listener and cleans up the tracking map.
     * 
     * @param deviceId The device ID to unregister from
     * @param type The data packet type to unregister
     * @return true if unregistration successful, false otherwise
     */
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

    /**
     * Registers connection, error, and battery listeners for a specific device.
     * Sets up all necessary listeners to monitor device state and handle events.
     * @param deviceId The device ID to register listeners for
     * @param muse The Muse device instance
     */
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

    /**
     * Unregisters all listeners for a specific device.
     * Removes connection, error, and data listeners and cleans up tracking maps.
     * 
     * @param deviceId The device ID to unregister listeners from
     */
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

    /**
     * Performs complete cleanup for a specific device.
     * Disconnects the device, unregisters all listeners, and removes it from tracking.
     * @param deviceId The device ID to cleanup
     */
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

    /**
     * Emits scan status events to the Flutter side.
     * Prefers the AppEvent path when available, falls back to generic event emission.
     * 
     * @param status The scan status (STARTED, STOPPED, etc.)
     * @param message Human-readable message describing the status
     */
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

    /**
     * Emits device discovery events to the Flutter side.
     * Sends information about discovered devices including count and scan status.
     * 
     * @param devices List of discovered device information maps
     */
    private fun emitDiscovery(devices: List<Map<String, Any>>) {
        emitter.emit(Constants.EventTypes.DEVICE_DISCOVERY, mapOf(
            "devices" to devices,
            "totalCount" to devices.size,
            "timestamp" to System.currentTimeMillis(),
            "scanActive" to isScanning
        ))
    }

    /**
     * Emits error events to the Flutter side.
     * Formats error information with appropriate operation context and timestamp.
     * 
     * @param type The type of error event
     * @param error The error message
     * @param details Optional additional error details
     */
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

    /**
     * MuseListener implementation that handles device discovery events.
     * Processes device list changes and emits discovery events to Flutter.
     */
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
     * Get comprehensive device information for a specific device.
     * Returns detailed device information including battery level if available.
     * @param deviceId Specific device ID or null for first available device
     * @return Map containing device information or null if device not found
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
     * Get comprehensive device information for all available devices.
     * Returns detailed information for all devices in the registry including battery levels.
     * @return List of device information maps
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
     * Get device model from Muse configuration.
     * Extracts the model information from the device's configuration.
     * @param deviceId The device ID to get model for
     * @return Device model string or null if not available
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
     * Get current preset for a device.
     * Retrieves the currently active preset configuration from the device.
     * @param deviceId The device ID to get preset for
     * @return Current preset name or null if not available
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
     * Get supported presets for a device based on its model.
     * Queries the preset configuration to determine which presets are available for the device.
     * @param deviceId The device ID to get presets for
     * @return List of supported preset information maps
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
     * Set preset for a device.
     * Applies a specific preset configuration to the device based on preset name.
     * @param deviceId The device ID to set preset for
     * @param presetName The name of the preset to apply
     * @return true if preset was set successfully, false otherwise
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


