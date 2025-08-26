package com.example.muse_app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.EventChannel

import com.choosemuse.libmuse.MuseManagerAndroid
import com.choosemuse.libmuse.Muse
import com.choosemuse.libmuse.MuseListener
import com.choosemuse.libmuse.MuseConnectionListener
import com.choosemuse.libmuse.MuseDataListener
import com.choosemuse.libmuse.MuseErrorListener

// Runtime permission handling imports
import android.Manifest
import android.content.pm.PackageManager
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import android.util.Log
import com.example.muse_app.utils.MuseLogger

class MainActivity : FlutterActivity() {
    
    companion object {
        private const val METHOD_CHANNEL_NAME = "muse_methods"
        private const val EVENT_CHANNEL_NAME = "muse_events"
        private const val TAG = "MainActivity"
        
        // Runtime permissions required for Muse SDK
        private val REQUIRED_PERMISSIONS = arrayOf(
            Manifest.permission.BLUETOOTH_SCAN,
            Manifest.permission.BLUETOOTH_CONNECT,
            Manifest.permission.ACCESS_FINE_LOCATION
        )
        private const val PERMISSION_REQUEST_CODE = 1001
    }
    
    private lateinit var methodChannel: MethodChannel
    private lateinit var eventChannel: EventChannel
    
    // Muse SDK Components
    private lateinit var museManager: MuseManagerAndroid
    
    // 4B.1: Per-device management maps
    private val deviceInstances = mutableMapOf<String, Muse>()
    private val connectionListeners = mutableMapOf<String, MuseConnectionListener>()
    private val dataListeners = mutableMapOf<String, MutableList<MuseDataListener>>()
    private val errorListeners = mutableMapOf<String, MuseErrorListener>()
    
    // 4B.4: Enhanced listener management per device instance
    
    /**
     * Comprehensive listener management for each device
     * Maps device ID to all its registered listeners for proper cleanup
     */
    private val deviceListeners = mutableMapOf<String, MutableList<Any>>()
    
    /**
     * Tracks listener types for each device for better organization
     */
    private val listenerTypes = mutableMapOf<String, MutableSet<String>>()
    
    private var isScanning = false
    private var isSdkInitialized = false
    
    // EventSinks for streaming data to Flutter
    private var eventSink: EventChannel.EventSink? = null
    
    // Muse SDK Listeners
    private val museListener = object : MuseListener() {
        override fun museListChanged() {
            try {
                val devices = museManager.getMuses()
                val deviceList = devices.map { muse ->
                    mapOf(
                        "id" to muse.macAddress,
                        "name" to (muse.getName() ?: "Unknown"),
                        "address" to muse.macAddress,
                        "isConnected" to (muse.getConnectionState() == com.choosemuse.libmuse.ConnectionState.CONNECTED),
                        "connectionState" to muse.getConnectionState().toString(),
                        "rssi" to -50, // TODO: Get real RSSI from scan data in Sub-Task 6C
                        "model" to (muse.getModel()?.toString() ?: "Unknown"),
                        "firmwareVersion" to "Unknown", // TODO: Get real firmware in Sub-Task 6C
                        "batteryLevel" to "Unknown", // TODO: Get battery level in Sub-Task 6C
                        "lastSeen" to System.currentTimeMillis(),
                        "isPaired" to false // TODO: Check pairing status in Sub-Task 6C
                    )
                }
                
                // Send enhanced device discovery event to Flutter
                eventSink?.success(mapOf(
                    "type" to "deviceDiscovery",
                    "data" to mapOf(
                        "devices" to deviceList,
                        "totalCount" to deviceList.size,
                        "timestamp" to System.currentTimeMillis(),
                        "scanActive" to isScanning
                    )
                ))
                
                Log.d(TAG, "Device discovery event sent: ${deviceList.size} devices found")
                
            } catch (e: Exception) {
                Log.e(TAG, "Error processing device discovery", e)
                
                // Send error event to Flutter
                eventSink?.success(mapOf(
                    "type" to "discoveryError",
                    "data" to mapOf(
                        "error" to "Failed to process device discovery",
                        "details" to e.message
                    )
                ))
            }
        }
    }
    
    // Permission checking method
    private fun hasRequiredPermissions(): Boolean {
        return REQUIRED_PERMISSIONS.all { permission ->
            ContextCompat.checkSelfPermission(this, permission) == PackageManager.PERMISSION_GRANTED
        }
    }
    
    // Permission request method
    private fun requestRequiredPermissions() {
        val permissionsToRequest = REQUIRED_PERMISSIONS.filter { permission ->
            ContextCompat.checkSelfPermission(this, permission) != PackageManager.PERMISSION_GRANTED
        }.toTypedArray()
        
        if (permissionsToRequest.isNotEmpty()) {
            ActivityCompat.requestPermissions(this, permissionsToRequest, PERMISSION_REQUEST_CODE)
        }
    }
    
    // Handle permission request results
    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        
        if (requestCode == PERMISSION_REQUEST_CODE) {
            val permissionStatus = permissions.zip(grantResults.toTypedArray()).associate { (permission, result) ->
                permission to (result == PackageManager.PERMISSION_GRANTED)
            }
            
            val allGranted = grantResults.all { it == PackageManager.PERMISSION_GRANTED }
            
            // Send permission status to Flutter
            eventSink?.success(mapOf(
                "type" to "permissionStatus",
                "data" to mapOf(
                    "status" to if (allGranted) "granted" else "denied",
                    "permissions" to permissionStatus,
                    "allGranted" to allGranted
                )
            ))
            
            // If all permissions are granted, try to initialize SDK
            if (allGranted && !isSdkInitialized) {
                Log.i(TAG, "All required permissions granted, initializing Muse SDK")
                val dummyResult = object : MethodChannel.Result {
                    override fun success(result: Any?) {
                        Log.i(TAG, "SDK initialized successfully after permissions granted")
                    }
                    override fun error(errorCode: String, errorMessage: String?, errorDetails: Any?) {
                        Log.e(TAG, "Failed to initialize SDK after permissions: $errorMessage")
                    }
                    override fun notImplemented() {
                        Log.w(TAG, "SDK initialization not implemented")
                    }
                }
                initializeMuseSDK(dummyResult)
            }
        }
    }
    
    // Report current permission status to Flutter
    private fun reportPermissionStatus() {
        val permissionStatus = REQUIRED_PERMISSIONS.associateWith { permission ->
            ContextCompat.checkSelfPermission(this, permission) == PackageManager.PERMISSION_GRANTED
        }
        
        val allGranted = permissionStatus.values.all { it }
        
        eventSink?.success(mapOf(
            "type" to "permissionStatus",
            "data" to mapOf(
                "status" to if (allGranted) "granted" else "denied",
                "permissions" to permissionStatus,
                "allGranted" to allGranted
            )
        ))
    }
    
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        // Set up MethodChannel for commands
        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, METHOD_CHANNEL_NAME)
        methodChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "initializeSDK" -> {
                    initializeMuseSDK(result)
                }
                "scanDevices" -> {
                    startDeviceScan(result)
                }
                "stopScan" -> {
                    stopDeviceScan(result)
                }
                "startDeviceScan" -> {
                    startDeviceScan(result)
                }
                "stopDeviceScan" -> {
                    stopDeviceScan(result)
                }
                "connectDevice" -> {
                    val deviceId = call.argument<String>("deviceId")
                    connectToDevice(deviceId, result)
                }
                "disconnectDevice" -> {
                    val deviceId = call.argument<String>("deviceId")
                    disconnectFromDevice(deviceId, result)
                }
                "startDataStream" -> {
                    val deviceId = call.argument<String>("deviceId")
                    startDataStreaming(deviceId, result)
                }
                "stopDataStream" -> {
                    val deviceId = call.argument<String>("deviceId")
                    stopDataStreaming(deviceId, result)
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
        
        // Set up EventChannel for real-time data
        eventChannel = EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL_NAME)
        eventChannel.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                eventSink = events
                reportPermissionStatus()
            }
            
            override fun onCancel(arguments: Any?) {
                eventSink = null
            }
        })
    }
    
    private fun initializeMuseSDK(result: MethodChannel.Result) {
        try {
            if (isSdkInitialized) {
                Log.i(TAG, "Muse SDK already initialized")
                result.success(true)
                return
            }
            
            if (!hasRequiredPermissions()) {
                Log.w(TAG, "Required permissions not granted, requesting permissions")
                requestRequiredPermissions()
                result.success(mapOf(
                    "status" to "permissions_required",
                    "message" to "Requesting required permissions"
                ))
                return
            }
            
            museManager = MuseManagerAndroid.getInstance()
            museManager.setMuseListener(museListener)
            museManager.setContext(this)
            
            isSdkInitialized = true
            MuseLogger.i("Muse SDK initialized successfully", TAG)
            result.success(true)
            
        } catch (e: Exception) {
            MuseLogger.e("Failed to initialize Muse SDK", TAG, e)
            isSdkInitialized = false
            result.error("SDK_INIT_ERROR", "Failed to initialize Muse SDK", e.message)
        }
    }
    
    private fun startDeviceScan(result: MethodChannel.Result) {
        try {
            if (!isSdkInitialized) {
                result.error("SDK_NOT_INITIALIZED", "Muse SDK not initialized", null)
                return
            }
            
            if (isScanning) {
                result.error("ALREADY_SCANNING", "Device scan already in progress", null)
                return
            }
            
            museManager.startListening()
            isScanning = true
            
            eventSink?.success(mapOf(
                "type" to "scanStatus",
                "data" to mapOf(
                    "status" to "started",
                    "timestamp" to System.currentTimeMillis(),
                    "message" to "Device scanning started"
                )
            ))
            
            MuseLogger.i("Device scanning started successfully", TAG)
            result.success(true)
            
        } catch (e: Exception) {
            Log.e(TAG, "Failed to start device scan", e)
            isScanning = false
            
            eventSink?.success(mapOf(
                "type" to "scanError",
                "data" to mapOf(
                    "error" to "Failed to start device scan",
                    "details" to e.message
                )
            ))
            
            result.error("SCAN_START_ERROR", "Failed to start device scan", e.message)
        }
    }
    
    private fun stopDeviceScan(result: MethodChannel.Result) {
        try {
            if (!isScanning) {
                result.error("NOT_SCANNING", "No device scan in progress", null)
                return
            }
            
            museManager.stopListening()
            isScanning = false
            
            eventSink?.success(mapOf(
                "type" to "scanStatus",
                "data" to mapOf(
                    "status" to "stopped",
                    "timestamp" to System.currentTimeMillis(),
                    "message" to "Device scanning stopped"
                )
            ))
            
            Log.i(TAG, "Device scanning stopped successfully")
            result.success(true)
            
        } catch (e: Exception) {
            Log.e(TAG, "Failed to stop device scan", e)
            
            eventSink?.success(mapOf(
                "type" to "scanError",
                "data" to mapOf(
                    "error" to "Failed to stop device scan",
                    "details" to e.message
                )
            ))
            
            result.error("SCAN_STOP_ERROR", "Failed to stop device scan", e.message)
        }
    }
    
    private fun connectToDevice(deviceId: String?, result: MethodChannel.Result) {
        if (!ensurePermissionsBeforeOperation("connectToDevice", result)) return
        
        if (deviceId == null) {
            result.error("INVALID_ARGUMENT", "Device ID is required", null)
            return
        }
        
        try {
            // Get or create device instance (no premature validation - allow lazy creation)
            val targetMuse = getOrCreateDeviceInstance(deviceId)
            if (targetMuse == null) {
                result.error("DEVICE_NOT_FOUND", "Device with ID $deviceId not found during discovery", null)
                return
            }
            
            // Check if device is already connected
            if (targetMuse.getConnectionState() == com.choosemuse.libmuse.ConnectionState.CONNECTED) {
                result.error("ALREADY_CONNECTED", "Device $deviceId is already connected", null)
                return
            }
            
            // Use the new listener management system
            registerDeviceListeners(deviceId, targetMuse)
            
            // Use runAsynchronously() - handles all connection logic automatically
            // This replaces the need for manual connect() + execute() loop
            targetMuse.runAsynchronously()
            result.success(true)
            
            Log.d(TAG, "Async connection initiated for device $deviceId with proper listener management")
            
        } catch (e: Exception) {
            Log.e(TAG, "Failed to connect to device $deviceId", e)
            // Clean up listeners on error
            unregisterDeviceListeners(deviceId)
            result.error("CONNECTION_ERROR", "Failed to connect to device", e.message)
        }
    }
    
    private fun disconnectFromDevice(deviceId: String?, result: MethodChannel.Result) {
        try {
            if (deviceId == null) {
                // Disconnect from all devices if no specific device ID
                val deviceIds = deviceInstances.keys.toList()
                if (deviceIds.isEmpty()) {
                    result.error("NO_DEVICES", "No devices connected", null)
                    return
                }
                
                deviceIds.forEach { id ->
                    cleanupDevice(id)
                }
                
                result.success(true)
                Log.d(TAG, "Disconnected from all devices")
            } else {
                // ADD VALIDATION HERE
                if (!validateDeviceWithError(deviceId, "disconnectFromDevice", result)) return
                
                // Disconnect from specific device
                val device = getDevice(deviceId)
                if (device == null) {
                    result.error("DEVICE_NOT_FOUND", "Device $deviceId not found", null)
                    return
                }
                
                cleanupDevice(deviceId)
                result.success(true)
                Log.d(TAG, "Disconnected from device $deviceId")
            }
            
        } catch (e: Exception) {
            Log.e(TAG, "Failed to disconnect device(s)", e)
            result.error("CONNECTION_ERROR", "Failed to disconnect device(s)", e.message)
        }
    }
    
    private fun startDataStreaming(deviceId: String?, result: MethodChannel.Result) {
        if (!ensurePermissionsBeforeOperation("startDataStreaming", result)) return
        
        try {
            if (deviceId == null) {
                // Start streaming on all connected devices
                val connectedDevices = deviceInstances.filterValues { 
                    it.getConnectionState() == com.choosemuse.libmuse.ConnectionState.CONNECTED 
                }
                
                if (connectedDevices.isEmpty()) {
                    result.error("NO_DEVICES", "No devices connected", null)
                    return
                }
                
                connectedDevices.values.forEach { muse ->
                    muse.enableDataTransmission(true)
                }
                
                result.success(true)
                Log.d(TAG, "Data streaming started on ${connectedDevices.size} devices")
            } else {
                // ADD VALIDATION HERE
                if (!validateDeviceWithError(deviceId, "startDataStreaming", result)) return
                
                // Start streaming on specific device
                val device = getDevice(deviceId)
                if (device == null) {
                    result.error("DEVICE_NOT_FOUND", "Device $deviceId not found", null)
                    return
                }
                
                if (device.getConnectionState() != com.choosemuse.libmuse.ConnectionState.CONNECTED) {
                    result.error("DEVICE_NOT_CONNECTED", "Device $deviceId is not connected", null)
                    return
                }
                
                device.enableDataTransmission(true)
                result.success(true)
                Log.d(TAG, "Data streaming started on device $deviceId")
            }
            
        } catch (e: Exception) {
            Log.e(TAG, "Failed to start data streaming", e)
            result.error("STREAMING_ERROR", "Failed to start data streaming", e.message)
        }
    }
    
    private fun stopDataStreaming(deviceId: String?, result: MethodChannel.Result) {
        if (!ensurePermissionsBeforeOperation("stopDataStreaming", result)) return
        
        try {
            if (deviceId == null) {
                // Stop streaming on all connected devices
                val connectedDevices = deviceInstances.filterValues { 
                    it.getConnectionState() == com.choosemuse.libmuse.ConnectionState.CONNECTED 
                }
                
                if (connectedDevices.isEmpty()) {
                    result.error("NO_DEVICES", "No devices connected", null)
                    return
                }
                
                connectedDevices.values.forEach { muse ->
                    muse.enableDataTransmission(false)
                }
                
                result.success(true)
                Log.d(TAG, "Data streaming stopped on ${connectedDevices.size} devices")
            } else {
                // ADD VALIDATION HERE
                if (!validateDeviceWithError(deviceId, "stopDataStreaming", result)) return
                
                // Stop streaming on specific device
                val device = getDevice(deviceId)
                if (device == null) {
                    result.error("DEVICE_NOT_FOUND", "Device $deviceId not found", null)
                    return
                }
                
                device.enableDataTransmission(false)
                result.success(true)
                Log.d(TAG, "Data streaming stopped on device $deviceId")
            }
            
        } catch (e: Exception) {
            Log.e(TAG, "Failed to stop data streaming", e)
            result.error("STREAMING_ERROR", "Failed to stop data streaming", e.message)
        }
    }
    
    private fun ensurePermissionsBeforeOperation(operation: String, result: MethodChannel.Result): Boolean {
        if (!hasRequiredPermissions()) {
            Log.w(TAG, "Required permissions not granted for operation: $operation")
            result.error("PERMISSION_DENIED", "Required permissions not granted", null)
            return false
        }
        return true
    }
    
    // 4B.1: Device management helper functions
    
    /**
     * Gets an existing Muse device instance or creates a new one if it doesn't exist
     */
    private fun getOrCreateDevice(deviceId: String): Muse? {
        return try {
            deviceInstances[deviceId] ?: run {
                val muses = museManager.getMuses()
                val muse = muses.find { it.macAddress == deviceId }
                if (muse != null) {
                    deviceInstances[deviceId] = muse
                    Log.d(TAG, "Created new device instance for $deviceId")
                    muse
                } else {
                    Log.w(TAG, "Device $deviceId not found in available devices")
                    null
                }
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error getting/creating device for $deviceId", e)
            null
        }
    }
    
    /**
     * Gets an existing Muse device instance (null if not found)
     */
    private fun getDevice(deviceId: String): Muse? {
        return deviceInstances[deviceId]
    }
    
    /**
     * Cleans up a device instance, unregisters listeners, and removes from maps
     */
    private fun cleanupDevice(deviceId: String) {
        try {
            val muse = deviceInstances[deviceId]
            if (muse != null) {
                // Send disconnection status event to Flutter BEFORE cleanup
                sendDisconnectionEvent(deviceId, muse)
                
                // Use the new listener management system
                unregisterDeviceListeners(deviceId)
                
                // Disconnect if still connected
                if (muse.getConnectionState() == com.choosemuse.libmuse.ConnectionState.CONNECTED) {
                    muse.disconnect()
                }
                
                // Remove from device instances map
                deviceInstances.remove(deviceId)
                
                Log.d(TAG, "Cleaned up device instance for $deviceId with proper listener cleanup")
            } else {
                // Device not found, but still send disconnection event in case UI is stuck
                sendDisconnectionEventForUnknownDevice(deviceId)
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error cleaning up device $deviceId", e)
            // Even on error, try to send disconnection event to unblock UI
            sendDisconnectionEventForUnknownDevice(deviceId)
        }
    }
    
    /**
     * Sends disconnection event for a known device
     */
    private fun sendDisconnectionEvent(deviceId: String, muse: Muse) {
        try {
            val deviceInfo = mapOf(
                "id" to muse.macAddress,
                "name" to (muse.getName() ?: "Unknown"),
                "address" to muse.macAddress,
                "connectionState" to "DISCONNECTED",
                "model" to (muse.getModel()?.toString() ?: "Unknown"),
                "firmwareVersion" to "Unknown"
            )
            
            eventSink?.success(mapOf(
                "type" to "connectionStatus",
                "data" to deviceInfo
            ))
            
            Log.d(TAG, "Disconnection event sent: DISCONNECTED for device ${muse.macAddress}")
        } catch (e: Exception) {
            Log.e(TAG, "Failed to send disconnection event for device $deviceId", e)
        }
    }
    
    /**
     * Sends disconnection event for devices not in the instances map
     */
    private fun sendDisconnectionEventForUnknownDevice(deviceId: String) {
        try {
            val deviceInfo = mapOf(
                "id" to deviceId,
                "name" to "Unknown",
                "address" to deviceId,
                "connectionState" to "DISCONNECTED",
                "model" to "Unknown",
                "firmwareVersion" to "Unknown"
            )
            
            eventSink?.success(mapOf(
                "type" to "connectionStatus",
                "data" to deviceInfo
            ))
            
            Log.d(TAG, "Disconnection event sent for unknown device: $deviceId")
        } catch (e: Exception) {
            Log.e(TAG, "Failed to send disconnection event for unknown device $deviceId", e)
        }
    }

    // 4B.2: Additional device instance pooling method
    
    /**
     * Gets an existing device instance or creates a new one if it doesn't exist
     * This is the enhanced version for device pooling
     */
    private fun getOrCreateDeviceInstance(deviceId: String): Muse? {
        return try {
            // First check if we already have this device instance
            deviceInstances[deviceId]?.let { existingDevice ->
                Log.d(TAG, "Reusing existing device instance for $deviceId")
                return existingDevice
            }
            
            // If not found, create new instance
            val muses = museManager.getMuses()
            val muse = muses.find { it.macAddress == deviceId }
            
            if (muse != null) {
                deviceInstances[deviceId] = muse
                Log.d(TAG, "Created new device instance for $deviceId in pool")
                muse
            } else {
                Log.w(TAG, "Device $deviceId not found in available devices")
                null
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error getting/creating device instance for $deviceId", e)
            null
        }
    }

    // 4B.3: Device validation before operations
    
    /**
     * Validates that a device exists and is in a valid state for operations
     * @param deviceId The device ID to validate
     * @return true if device is valid, false otherwise
     */
    private fun validateDevice(deviceId: String): Boolean {
        return try {
            // Check if device exists in our instance map
            val device = deviceInstances[deviceId]
            if (device == null) {
                Log.w(TAG, "Device validation failed: $deviceId not found in device instances")
                return false
            }
            
            // Check if device is still available in Muse Manager
            val availableDevices = museManager.getMuses()
            val isStillAvailable = availableDevices.any { it.macAddress == deviceId }
            if (!isStillAvailable) {
                Log.w(TAG, "Device validation failed: $deviceId no longer available")
                return false
            }
            
            // Check device connection state
            val connectionState = device.getConnectionState()
            val isValidState = connectionState != com.choosemuse.libmuse.ConnectionState.DISCONNECTED
            
            if (!isValidState) {
                Log.w(TAG, "Device validation failed: $deviceId in invalid state: $connectionState")
                return false
            }
            
            Log.d(TAG, "Device validation passed for $deviceId")
            true
            
        } catch (e: Exception) {
            Log.e(TAG, "Device validation error for $deviceId", e)
            false
        }
    }
    
    /**
     * Validates device and returns appropriate error message if validation fails
     * @param deviceId The device ID to validate
     * @param operation The operation being performed (for error context)
     * @param result The method channel result to send error to
     * @return true if validation passed, false if failed (error already sent)
     */
    private fun validateDeviceWithError(deviceId: String, operation: String, result: MethodChannel.Result): Boolean {
        if (!validateDevice(deviceId)) {
            val errorMessage = "Device validation failed for operation: $operation"
            Log.e(TAG, "$errorMessage - Device ID: $deviceId")
            result.error("DEVICE_VALIDATION_FAILED", errorMessage, mapOf(
                "deviceId" to deviceId,
                "operation" to operation
            ))
            return false
        }
        return true
    }

    /**
     * Registers all necessary listeners for a device
     * @param deviceId The device ID to register listeners for
     * @param muse The Muse device instance
     */
    private fun registerDeviceListeners(deviceId: String, muse: Muse) {
        try {
            // Initialize listener collections for this device
            deviceListeners.putIfAbsent(deviceId, mutableListOf())
            listenerTypes.putIfAbsent(deviceId, mutableSetOf())
            
            // Create connection listener
            val connectionListener = createConnectionListener(deviceId)
            connectionListeners[deviceId] = connectionListener
            deviceListeners[deviceId]?.add(connectionListener)
            listenerTypes[deviceId]?.add("connection")
            
            // Create error listener
            val errorListener = createErrorListener(deviceId)
            errorListeners[deviceId] = errorListener
            deviceListeners[deviceId]?.add(errorListener)
            listenerTypes[deviceId]?.add("error")
            
            // Register listeners with the Muse device
            muse.registerConnectionListener(connectionListener)
            muse.registerErrorListener(errorListener)
            
            Log.d(TAG, "Registered listeners for device $deviceId: ${listenerTypes[deviceId]}")
            
            // Log initial connection state
            Log.d(TAG, "Initial connection state for device $deviceId: ${muse.getConnectionState()}")
            
        } catch (e: Exception) {
            Log.e(TAG, "Error registering listeners for device $deviceId", e)
            // Clean up any partially registered listeners
            unregisterDeviceListeners(deviceId)
        }
    }
    
    /**
     * Creates a connection listener for a specific device
     */
    private fun createConnectionListener(deviceId: String): MuseConnectionListener {
        return object : MuseConnectionListener() {
            override fun receiveMuseConnectionPacket(packet: com.choosemuse.libmuse.MuseConnectionPacket?, muse: Muse?) {
                try {
                    if (muse != null) {
                        val connectionState = muse.getConnectionState()
                        val deviceInfo = mapOf(
                            "id" to muse.macAddress,
                            "name" to (muse.getName() ?: "Unknown"),
                            "address" to muse.macAddress,
                            "connectionState" to connectionState.toString(),
                            "model" to (muse.getModel()?.toString() ?: "Unknown"),
                            "firmwareVersion" to "Unknown"
                        )
                        
                        eventSink?.success(mapOf(
                            "type" to "connectionStatus",
                            "data" to deviceInfo
                        ))
                        
                        Log.d(TAG, "Connection status event sent: $connectionState for device ${muse.macAddress}")
                        
                        // Don't call cleanupDevice here - that creates a circular dependency
                        // The cleanupDevice will be called explicitly when disconnect is requested
                        if (connectionState == com.choosemuse.libmuse.ConnectionState.DISCONNECTED) {
                            Log.d(TAG, "Device $deviceId reported disconnection via listener")
                        }
                    }
                } catch (e: Exception) {
                    Log.e(TAG, "Error processing connection packet for device $deviceId", e)
                    
                    eventSink?.success(mapOf(
                        "type" to "connectionError",
                        "data" to mapOf(
                            "error" to "Failed to process connection status",
                            "details" to e.message,
                            "deviceId" to deviceId
                        )
                    ))
                }
            }
        }
    }
    
    /**
     * Creates an error listener for a specific device
     */
    private fun createErrorListener(deviceId: String): MuseErrorListener {
        return object : MuseErrorListener() {
            override fun receiveError(error: com.choosemuse.libmuse.Error, muse: Muse) {
                try {
                    Log.e(TAG, "Error received for device $deviceId: ${error.getInfo()}")
                    
                    eventSink?.success(mapOf(
                        "type" to "deviceError",
                        "data" to mapOf(
                            "deviceId" to deviceId,
                            "errorCode" to error.getCode().toString(),
                            "errorMessage" to error.getInfo(),
                            "errorType" to error.getType().toString()
                        )
                    ))
                } catch (e: Exception) {
                    Log.e(TAG, "Error processing error for device $deviceId", e)
                }
            }
        }
    }

    /**
     * Unregisters all listeners for a device and cleans up resources
     * @param deviceId The device ID to unregister listeners for
     */
    private fun unregisterDeviceListeners(deviceId: String) {
        try {
            val muse = deviceInstances[deviceId]

            if (muse != null) {
                // One-shot cleanup; avoids needing MuseDataPacketType per data listener
                muse.unregisterAllListeners()
                Log.d(TAG, "Unregistered all listeners for device $deviceId")
            }

            // Clean up local tracking maps
            deviceListeners.remove(deviceId)
            listenerTypes.remove(deviceId)
            connectionListeners.remove(deviceId)
            errorListeners.remove(deviceId)
            dataListeners.remove(deviceId)

        } catch (e: Exception) {
            Log.e(TAG, "Error unregistering listeners for device $deviceId", e)
        }
    }

    override fun onDestroy() {
        super.onDestroy()
        
        try {
            // Clean up all device instances
            val deviceIds = deviceInstances.keys.toList()
            deviceIds.forEach { deviceId ->
                cleanupDevice(deviceId)
            }
            
            // Stop scanning if active
            if (isScanning) {
                museManager.stopListening()
                isScanning = false
            }
            
            Log.d(TAG, "MainActivity destroyed, all devices cleaned up")
            
        } catch (e: Exception) {
            Log.e(TAG, "Error during cleanup", e)
        }
    }
}