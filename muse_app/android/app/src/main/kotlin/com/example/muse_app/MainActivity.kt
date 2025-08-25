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
        private const val TAG = "MainActivity" // Add our own TAG constant
        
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
    private var currentMuse: Muse? = null
    private var isScanning = false
    private var isSdkInitialized = false // Add this line
    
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
    
    private val connectionListener = object : MuseConnectionListener() {
        override fun receiveMuseConnectionPacket(packet: com.choosemuse.libmuse.MuseConnectionPacket?, muse: Muse?) {
            // Implement connection status event emission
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
                    
                    // Send connection status event to Flutter
                    eventSink?.success(mapOf(
                        "type" to "connectionStatus",
                        "data" to deviceInfo
                    ))
                    
                    Log.d(TAG, "Connection status event sent: $connectionState for device ${muse.macAddress}")
                }
            } catch (e: Exception) {
                Log.e(TAG, "Error processing connection packet", e)
                
                // Send error event to Flutter
                eventSink?.success(mapOf(
                    "type" to "connectionError",
                    "data" to mapOf(
                        "error" to "Failed to process connection status",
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
                // We need to call initializeMuseSDK without a result parameter
                // So we'll create a simple result handler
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
                "connectDevice" -> {
                    val deviceId = call.argument<String>("deviceId")
                    connectToDevice(deviceId, result)
                }
                "disconnectDevice" -> {
                    disconnectFromDevice(result)
                }
                "startDataStream" -> {
                    startDataStreaming(result)
                }
                "stopDataStream" -> {
                    stopDataStreaming(result)
                }
                // ADD THESE TWO MISSING METHODS:
                "startDeviceScan" -> {
                    startDeviceScan(result)
                }
                "stopDeviceScan" -> {
                    stopDeviceScan(result)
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
                // Report current permission status when Flutter starts listening
                reportPermissionStatus()
            }
            
            override fun onCancel(arguments: Any?) {
                eventSink = null
            }
        })
    }
    
    private fun initializeMuseSDK(result: MethodChannel.Result) {
        try {
            // Check if SDK is already initialized
            if (isSdkInitialized) {
                Log.i(TAG, "Muse SDK already initialized")
                result.success(true)
                return
            }
            
            // Check permissions before initializing SDK
            if (!hasRequiredPermissions()) {
                Log.w(TAG, "Required permissions not granted, requesting permissions")
                requestRequiredPermissions()
                // Send a specific result indicating permissions are needed
                result.success(mapOf(
                    "status" to "permissions_required",
                    "message" to "Requesting required permissions"
                ))
                return
            }
            
            // Initialize Muse SDK
            museManager = MuseManagerAndroid.getInstance()
            museManager.setMuseListener(museListener)
            
            // Set the context before any operations - this is required for startListening()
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
            
            // Start listening for Muse devices
            museManager.startListening()
            isScanning = true
            
            // Send scan started event to Flutter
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
            
            // Send scan error event to Flutter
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
            
            // Stop listening for Muse devices
            museManager.stopListening()
            isScanning = false
            
            // Send scan stopped event to Flutter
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
            
            // Send scan error event to Flutter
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
            val muses = museManager.getMuses()
            val targetMuse = muses.find { it.macAddress == deviceId }
            
            if (targetMuse != null) {
                currentMuse = targetMuse
                targetMuse.registerConnectionListener(connectionListener)
                targetMuse.connect()
                result.success(true)
            } else {
                result.error("DEVICE_NOT_FOUND", "Device with ID $deviceId not found", null)
            }
        } catch (e: Exception) {
            result.error("CONNECTION_ERROR", "Failed to connect to device", e.message)
        }
    }
    
    private fun disconnectFromDevice(result: MethodChannel.Result) {
        try {
            currentMuse?.let { muse ->
                muse.disconnect()
                currentMuse = null
                result.success(true)
            } ?: run {
                result.error("NO_DEVICE", "No device connected", null)
            }
        } catch (e: Exception) {
            result.error("CONNECTION_ERROR", "Failed to disconnect device", e.message)
        }
    }
    
    private fun startDataStreaming(result: MethodChannel.Result) {
        if (!ensurePermissionsBeforeOperation("startDataStreaming", result)) return
        
        try {
            currentMuse?.let { muse ->
                muse.enableDataTransmission(true)
                result.success(true)
            } ?: run {
                result.error("NO_DEVICE", "No device connected", null)
            }
        } catch (e: Exception) {
            result.error("STREAMING_ERROR", "Failed to start data streaming", e.message)
        }
    }
    
    private fun stopDataStreaming(result: MethodChannel.Result) {
        if (!ensurePermissionsBeforeOperation("stopDataStreaming", result)) return
        
        try {
            currentMuse?.let { muse ->
                muse.enableDataTransmission(false)
                result.success(true)
            } ?: run {
                result.error("NO_DEVICE", "No device connected", null)
            }
        } catch (e: Exception) {
            result.error("STREAMING_ERROR", "Failed to stop data streaming", e.message)
        }
    }

    // Add this helper method after the existing permission methods
    private fun ensurePermissionsBeforeOperation(operation: String, result: MethodChannel.Result): Boolean {
        if (!hasRequiredPermissions()) {
            Log.w(TAG, "Required permissions not granted for operation: $operation")
            result.error("PERMISSION_DENIED", "Required permissions not granted", null)
            return false
        }
        return true
    }
    

}