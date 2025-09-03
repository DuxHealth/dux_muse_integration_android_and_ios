package com.example.muse_app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.EventChannel

import com.choosemuse.libmuse.MuseManagerAndroid
import com.choosemuse.libmuse.Muse
import com.choosemuse.libmuse.MuseListener
 

// Runtime permission handling imports
import android.Manifest
import android.content.pm.PackageManager
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import android.util.Log
import com.example.muse_app.utils.DuxMuseLogger as MuseLogger
import com.example.muse_app.config.Constants
import com.example.muse_app.permissions.PermissionManager
import com.example.muse_app.bridge.FlutterBridge
import com.example.muse_app.muse.MuseService

/**
 * Main activity for the Muse Android application.
 * 
 * This activity serves as the primary entry point for the Flutter application and manages
 * the integration between Flutter and the native Muse SDK. It handles device discovery,
 * connection management, data streaming, and permission management.
 * 
 * Key responsibilities:
 * - Initialize and manage the Muse SDK
 * - Handle device scanning and discovery
 * - Manage device connections and disconnections
 * - Coordinate data streaming operations
 * - Handle runtime permissions for Bluetooth and location access
 * - Bridge Flutter method calls to native Muse SDK operations
 * 
 * @constructor Creates a new MainActivity instance
 */
class MainActivity : FlutterActivity() {
    
    companion object {
        /** Log tag for this activity */
        private const val TAG = "MainActivity"
    }
    
    // Muse SDK Components
    /** Muse SDK manager instance for device operations */
    private lateinit var museManager: MuseManagerAndroid
    
    // Permission management
    /** Manager for handling runtime permissions */
    private lateinit var permissionManager: PermissionManager
    
    // Flutter bridge
    /** Bridge for Flutter-native communication */
    private lateinit var bridge: FlutterBridge
    
    // Device maps moved to MuseService/DeviceRegistry
    
    /** Flag indicating if device scanning is currently active */
    private var isScanning = false
    /** Flag indicating if the Muse SDK has been initialized */
    private var isSdkInitialized = false
    
    // Muse service (init + scanning delegated here)
    /** Service for managing Muse device operations */
    private lateinit var museService: MuseService
    
    /**
     * Sends an event to the Flutter side through the bridge.
     * 
     * @param type The event type identifier
     * @param data The event data payload
     */
    private fun sendEvent(type: String, data: Map<String, Any>) {
        bridge.emit(type, data)
    }
    
    /**
     * Sends an error event to the Flutter side with standardized error payload structure.
     * 
     * @param type The error event type
     * @param error The error message
     * @param details Optional additional error details
     * @param deviceId Optional device ID associated with the error
     */
    private fun sendErrorEvent(type: String, error: String, details: String? = null, deviceId: String? = null) {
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
        deviceId?.let { errorData[Constants.ErrorPayload.DEVICE_ID] = it }
        sendEvent(type, errorData)
    }
    
    /**
     * Sends a device-related event to the Flutter side.
     * 
     * @param type The event type
     * @param deviceInfo The device information payload
     */
    private fun sendDeviceEvent(type: String, deviceInfo: Map<String, Any>) {
        sendEvent(type, deviceInfo)
    }
    
    /**
     * Sends a scan status event to the Flutter side.
     * 
     * @param status The scan status (e.g., "started", "stopped")
     * @param message Human-readable message describing the status
     */
    private fun sendScanEvent(status: String, message: String) {
        sendEvent(Constants.EventTypes.SCAN_STATUS, mapOf(
            "status" to status,
            "timestamp" to System.currentTimeMillis(),
            "message" to message
        ))
    }
    
    /**
     * Builds device information map from a Muse device instance.
     * 
     * @param muse The Muse device instance
     * @param includeExtendedInfo Whether to include extended device information
     * @return Map containing device information
     */
    private fun buildDeviceInfo(muse: Muse, includeExtendedInfo: Boolean = false): Map<String, Any> {
        return com.example.muse_app.muse.DeviceInfoMapper.build(muse, includeExtendedInfo)
    }
    
    // Muse SDK Listeners
    private val museListener = object : MuseListener() {
        override fun museListChanged() {
            try {
                val devices = museManager.getMuses()
                val deviceList = devices.map { muse -> buildDeviceInfo(muse, includeExtendedInfo = true) }
                
                // Send enhanced device discovery event to Flutter
                sendEvent(Constants.EventTypes.DEVICE_DISCOVERY, mapOf(
                    "devices" to deviceList,
                    "totalCount" to deviceList.size,
                    "timestamp" to System.currentTimeMillis(),
                    "scanActive" to isScanning
                ))
                
                MuseLogger.d("Device discovery event sent: ${deviceList.size} devices found", TAG)
                
            } catch (e: Exception) {
                MuseLogger.e("Error processing device discovery", TAG, e)
                
                // Send error event to Flutter
                sendErrorEvent(Constants.EventTypes.DISCOVERY_ERROR, "Failed to process device discovery", e.message)
            }
        }
    }
    
    /**
     * Checks if all required permissions are granted.
     * Delegates to PermissionManager for permission validation.
     * 
     * @return true if all required permissions are granted, false otherwise
     */
    private fun hasRequiredPermissions(): Boolean {
        return permissionManager.hasRequiredPermissions()
    }
    
    /**
     * Requests all required permissions from the user.
     * Delegates to PermissionManager for permission request handling.
     */
    private fun requestRequiredPermissions() {
        permissionManager.requestRequiredPermissions(this)
    }
    
    /**
     * Handles permission request results from the system.
     * Delegates to PermissionManager for result processing and emits permission status events.
     * 
     * @param requestCode The request code passed to requestPermissions()
     * @param permissions The requested permissions
     * @param grantResults The grant results for the corresponding permissions
     */
    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        
        val report = permissionManager.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (report != null) {
            // Send permission status to Flutter
            sendEvent(Constants.EventTypes.PERMISSION_STATUS, mapOf(
                "status" to if (report.allGranted) Constants.Status.GRANTED else Constants.Status.DENIED,
                "permissions" to report.permissions,
                "allGranted" to report.allGranted
            ))
            
            // If all permissions are granted, try to initialize SDK
            if (report.allGranted && !isSdkInitialized) {
                MuseLogger.i("All required permissions granted, initializing Muse SDK", TAG)
                val dummyResult = object : MethodChannel.Result {
                    override fun success(result: Any?) {
                        MuseLogger.i("SDK initialized successfully after permissions granted", TAG)
                    }
                    override fun error(errorCode: String, errorMessage: String?, errorDetails: Any?) {
                        MuseLogger.e("Failed to initialize SDK after permissions: $errorDetails", TAG)
                    }
                    override fun notImplemented() {
                        MuseLogger.w("SDK initialization not implemented", TAG)
                    }
                }
                initializeMuseSDK(dummyResult)
            }
        }
    }
    
    /**
     * Reports the current permission status to the Flutter side.
     * Delegates to PermissionManager for status retrieval and emits permission status events.
     */
    private fun reportPermissionStatus() {
        val permissionStatus = permissionManager.permissionsStatus()
        val allGranted = permissionStatus.values.all { it }
        
        sendEvent(Constants.EventTypes.PERMISSION_STATUS, mapOf(
            "status" to if (allGranted) Constants.Status.GRANTED else Constants.Status.DENIED,
            "permissions" to permissionStatus,
            "allGranted" to allGranted
        ))
    }
    
    /**
     * Configures the Flutter engine with method channels and event channels.
     * Sets up the FlutterBridge with callbacks and initializes the MuseService.
     * 
     * @param flutterEngine The Flutter engine to configure
     */
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        // Initialize PermissionManager
        permissionManager = PermissionManager.forContext(this)
        
        // Initialize MuseService with emitter that uses existing sendEvent surface
        museService = MuseService(
            context = this,
            emitter = object : MuseService.EventEmitterEx {
                override fun emit(type: String, data: Map<String, Any>) {
                    sendEvent(type, data)
                }
                override fun emitEvent(event: com.example.muse_app.bridge.events.AppEvent) {
                    bridge.emit(event)
                }
            }
        )
        
        // Initialize and bind FlutterBridge
        bridge = FlutterBridge(
            messenger = flutterEngine.dartExecutor.binaryMessenger,
            permissions = permissionManager,
            callbacks = object : FlutterBridge.Callbacks {
                override fun initializeSdk(result: MethodChannel.Result) {
                    this@MainActivity.initializeMuseSDK(result)
                }
                override fun startDeviceScan(result: MethodChannel.Result) {
                    this@MainActivity.startDeviceScan(result)
                }
                override fun stopDeviceScan(result: MethodChannel.Result) {
                    this@MainActivity.stopDeviceScan(result)
                }
                override fun connectDevice(deviceId: String?, result: MethodChannel.Result) {
                    if (deviceId == null) {
                        result.error(Constants.ErrorCodes.INVALID_ARGUMENT, "Device ID is required", null)
                        return
                    }
                    val ok = museService.connect(deviceId)
                    if (ok) result.success(true) else result.error(Constants.ErrorCodes.CONNECTION_ERROR, "Failed to connect to device", null)
                }
                override fun disconnectDevice(deviceId: String?, result: MethodChannel.Result) {
                    val ok = museService.disconnect(deviceId)
                    if (ok) result.success(true) else result.error(Constants.ErrorCodes.CONNECTION_ERROR, "Failed to disconnect device(s)", null)
                }
                override fun startDataStream(deviceId: String?, result: MethodChannel.Result) {
                    this@MainActivity.startDataStreaming(deviceId, result)
                }
                override fun stopDataStream(deviceId: String?, result: MethodChannel.Result) {
                    this@MainActivity.stopDataStreaming(deviceId, result)
                }
                override fun startEeg(deviceId: String?, result: MethodChannel.Result) {
                    val ok = museService.startEeg(deviceId)
                    if (ok) result.success(true) else result.error(Constants.ErrorCodes.STREAMING_ERROR, "Failed to start EEG listener", null)
                }
                override fun stopEeg(deviceId: String?, result: MethodChannel.Result) {
                    val ok = museService.stopEeg(deviceId)
                    if (ok) result.success(true) else result.error(Constants.ErrorCodes.STREAMING_ERROR, "Failed to stop EEG listener", null)
                }
                override fun startPpg(deviceId: String?, result: MethodChannel.Result) {
                    val ok = museService.startPpg(deviceId)
                    if (ok) result.success(true) else result.error(Constants.ErrorCodes.STREAMING_ERROR, "Failed to start PPG listener", null)
                }
                override fun stopPpg(deviceId: String?, result: MethodChannel.Result) {
                    val ok = museService.stopPpg(deviceId)
                    if (ok) result.success(true) else result.error(Constants.ErrorCodes.STREAMING_ERROR, "Failed to stop PPG listener", null)
                }
                override fun startFnir(deviceId: String?, result: MethodChannel.Result) {
                    val ok = museService.startFnir(deviceId)
                    if (ok) result.success(true) else result.error(Constants.ErrorCodes.STREAMING_ERROR, "Failed to start FNIR listener", null)
                }
                override fun stopFnir(deviceId: String?, result: MethodChannel.Result) {
                    val ok = museService.stopFnir(deviceId)
                    if (ok) result.success(true) else result.error(Constants.ErrorCodes.STREAMING_ERROR, "Failed to stop FNIR listener", null)
                }
                // Quality measurement controls
                override fun startEegQuality(deviceId: String?, result: MethodChannel.Result) {
                    val ok = museService.startEegQuality(deviceId)
                    if (ok) result.success(true) else result.error(Constants.ErrorCodes.QUALITY_START_ERROR, "Failed to start EEG quality measurement", null)
                }
                override fun stopEegQuality(deviceId: String?, result: MethodChannel.Result) {
                    val ok = museService.stopEegQuality(deviceId)
                    if (ok) result.success(true) else result.error(Constants.ErrorCodes.QUALITY_STOP_ERROR, "Failed to stop EEG quality measurement", null)
                }
                override fun startPpgQuality(deviceId: String?, result: MethodChannel.Result) {
                    val ok = museService.startPpgQuality(deviceId)
                    if (ok) result.success(true) else result.error(Constants.ErrorCodes.QUALITY_START_ERROR, "Failed to start PPG quality measurement", null)
                }
                override fun stopPpgQuality(deviceId: String?, result: MethodChannel.Result) {
                    val ok = museService.stopPpgQuality(deviceId)
                    if (ok) result.success(true) else result.error(Constants.ErrorCodes.QUALITY_STOP_ERROR, "Failed to stop PPG quality measurement", null)
                }
                override fun startFnirQuality(deviceId: String?, result: MethodChannel.Result) {
                    val ok = museService.startFnirQuality(deviceId)
                    if (ok) result.success(true) else result.error(Constants.ErrorCodes.QUALITY_START_ERROR, "Failed to start FNIR quality measurement", null)
                }
                override fun stopFnirQuality(deviceId: String?, result: MethodChannel.Result) {
                    val ok = museService.stopFnirQuality(deviceId)
                    if (ok) result.success(true) else result.error(Constants.ErrorCodes.QUALITY_STOP_ERROR, "Failed to stop FNIR quality measurement", null)
                }
                override fun startArtifacts(deviceId: String?, result: MethodChannel.Result) {
                    val ok = museService.startArtifacts(deviceId)
                    if (ok) result.success(true) else result.error(Constants.ErrorCodes.QUALITY_START_ERROR, "Failed to start artifacts measurement", null)
                }
                override fun stopArtifacts(deviceId: String?, result: MethodChannel.Result) {
                    val ok = museService.stopArtifacts(deviceId)
                    if (ok) result.success(true) else result.error(Constants.ErrorCodes.QUALITY_STOP_ERROR, "Failed to stop artifacts measurement", null)
                }
                override fun getDeviceInfo(deviceId: String?, result: MethodChannel.Result) {
                    try {
                        if (!isSdkInitialized) {
                            result.error(Constants.ErrorCodes.SDK_NOT_INITIALIZED, "Muse SDK not initialized", null)
                            return
                        }
                        
                        val deviceInfo = museService.getDeviceInfo(deviceId)
                        if (deviceInfo != null) {
                            result.success(deviceInfo)
                        } else {
                            result.error(Constants.ErrorCodes.DEVICE_NOT_FOUND, "Device not found", null)
                        }
                    } catch (e: Exception) {
                        MuseLogger.e("Error getting device info for $deviceId", TAG, e)
                        result.error(Constants.ErrorCodes.DEVICE_INFO_ERROR, "Failed to get device info", e.message)
                    }
                }
                override fun getAllDeviceInfo(result: MethodChannel.Result) {
                    try {
                        if (!isSdkInitialized) {
                            result.error(Constants.ErrorCodes.SDK_NOT_INITIALIZED, "Muse SDK not initialized", null)
                            return
                        }
                        
                        val allDeviceInfo = museService.getAllDeviceInfo()
                        result.success(allDeviceInfo)
                    } catch (e: Exception) {
                        MuseLogger.e("Error getting all device info", TAG, e)
                        result.error(Constants.ErrorCodes.DEVICE_INFO_ERROR, "Failed to get all device info", e.message)
                    }
                }
                
                // Preset management callbacks
                override fun getSupportedPresets(deviceId: String?, result: MethodChannel.Result) {
                    try {
                        if (!isSdkInitialized) {
                            result.error(Constants.ErrorCodes.SDK_NOT_INITIALIZED, "Muse SDK not initialized", null)
                            return
                        }
                        
                        val supportedPresets = museService.getSupportedPresets(deviceId)
                        result.success(supportedPresets)
                    } catch (e: Exception) {
                        MuseLogger.e("Error getting supported presets for device $deviceId", TAG, e)
                        result.error(Constants.ErrorCodes.DEVICE_INFO_ERROR, "Failed to get supported presets", e.message)
                    }
                }
                
                override fun getCurrentPreset(deviceId: String?, result: MethodChannel.Result) {
                    try {
                        if (!isSdkInitialized) {
                            result.error(Constants.ErrorCodes.SDK_NOT_INITIALIZED, "Muse SDK not initialized", null)
                            return
                        }
                        
                        val currentPreset = museService.getCurrentPreset(deviceId)
                        if (currentPreset != null) {
                            result.success(currentPreset)
                        } else {
                            result.error(Constants.ErrorCodes.DEVICE_NOT_FOUND, "Device not found or no preset set", null)
                        }
                    } catch (e: Exception) {
                        MuseLogger.e("Error getting current preset for device $deviceId", TAG, e)
                        result.error(Constants.ErrorCodes.DEVICE_INFO_ERROR, "Failed to get current preset", e.message)
                    }
                }
                
                override fun setPreset(deviceId: String?, presetName: String?, result: MethodChannel.Result) {
                    try {
                        if (!isSdkInitialized) {
                            result.error(Constants.ErrorCodes.SDK_NOT_INITIALIZED, "Muse SDK not initialized", null)
                            return
                        }
                        
                        if (presetName == null) {
                            result.error(Constants.ErrorCodes.INVALID_ARGUMENT, "Preset name is required", null)
                            return
                        }
                        
                        val success = museService.setPreset(deviceId, presetName)
                        if (success) {
                            result.success(true)
                        } else {
                            result.error(Constants.ErrorCodes.DEVICE_ERROR_GENERIC, "Failed to set preset $presetName", null)
                        }
                    } catch (e: Exception) {
                        MuseLogger.e("Error setting preset $presetName for device $deviceId", TAG, e)
                        result.error(Constants.ErrorCodes.DEVICE_ERROR_GENERIC, "Failed to set preset", e.message)
                    }
                }
                // EEG-derived data controls
                override fun startHsiPrecision(deviceId: String?, result: MethodChannel.Result) {
                    val ok = museService.startHsiPrecision(deviceId)
                    if (ok) result.success(true) else result.error(Constants.ErrorCodes.QUALITY_START_ERROR, "Failed to start HSI precision measurement", null)
                }
                override fun stopHsiPrecision(deviceId: String?, result: MethodChannel.Result) {
                    val ok = museService.stopHsiPrecision(deviceId)
                    if (ok) result.success(true) else result.error(Constants.ErrorCodes.QUALITY_STOP_ERROR, "Failed to stop HSI precision measurement", null)
                }
                override fun startBandPowers(deviceId: String?, result: MethodChannel.Result) {
                    val ok = museService.startBandPowers(deviceId)
                    if (ok) result.success(true) else result.error(Constants.ErrorCodes.QUALITY_START_ERROR, "Failed to start band powers measurement", null)
                }
                override fun stopBandPowers(deviceId: String?, result: MethodChannel.Result) {
                    val ok = museService.stopBandPowers(deviceId)
                    if (ok) result.success(true) else result.error(Constants.ErrorCodes.QUALITY_STOP_ERROR, "Failed to stop band powers measurement", null)
                }
                override fun startEegDerived(deviceId: String?, result: MethodChannel.Result) {
                    val ok = museService.startEegDerived(deviceId)
                    if (ok) result.success(true) else result.error(Constants.ErrorCodes.QUALITY_START_ERROR, "Failed to start EEG-derived measurement", null)
                }
                override fun stopEegDerived(deviceId: String?, result: MethodChannel.Result) {
                    val ok = museService.stopEegDerived(deviceId)
                    if (ok) result.success(true) else result.error(Constants.ErrorCodes.QUALITY_STOP_ERROR, "Failed to stop EEG-derived measurement", null)
                }
                // QUANTIZATION
                override fun startQuantization(deviceId: String?, result: MethodChannel.Result) {
                    val ok = museService.startQuantization(deviceId)
                    if (ok) result.success(true) else result.error(Constants.ErrorCodes.STREAMING_ERROR, "Failed to start QUANTIZATION listener", null)
                }
                override fun stopQuantization(deviceId: String?, result: MethodChannel.Result) {
                    val ok = museService.stopQuantization(deviceId)
                    if (ok) result.success(true) else result.error(Constants.ErrorCodes.STREAMING_ERROR, "Failed to stop QUANTIZATION listener", null)
                }
            }
        )
        bridge.bind()
    }
    
    /**
     * Initializes the Muse SDK and sets up the MuseManager.
     * Handles permission validation and delegates SDK initialization to MuseService.
     * 
     * @param result The method channel result to return the initialization status
     */
    private fun initializeMuseSDK(result: MethodChannel.Result) {
        try {
            if (isSdkInitialized) {
                MuseLogger.i("Muse SDK already initialized", TAG)
                result.success(true)
                return
            }
            
            if (!hasRequiredPermissions()) {
                MuseLogger.w("Required permissions not granted, requesting permissions", TAG)
                requestRequiredPermissions()
                result.success(mapOf(
                    "status" to Constants.Status.PERMISSIONS_REQUIRED,
                    "message" to "Requesting required permissions"
                ))
                return
            }
            
            // Delegate SDK initialization to MuseService
            val ok = museService.initialize()
            if (!ok) {
                isSdkInitialized = false
                result.error(Constants.ErrorCodes.SDK_INIT_ERROR, "Failed to initialize Muse SDK", null)
                return
            }
            // Expose MuseManager for legacy code paths (connect/stream) until fully migrated
            museManager = museService.getMuseManager()
            
            isSdkInitialized = true
            MuseLogger.i("Muse SDK initialized successfully", TAG)
            result.success(true)
            
        } catch (e: Exception) {
            MuseLogger.e("Failed to initialize Muse SDK", TAG, e)
            isSdkInitialized = false
            result.error(Constants.ErrorCodes.SDK_INIT_ERROR, "Failed to initialize Muse SDK", e.message)
        }
    }
    
    /**
     * Starts scanning for available Muse devices.
     * Validates SDK initialization and delegates to MuseService for scanning operations.
     * 
     * @param result The method channel result to return the scan start status
     */
    private fun startDeviceScan(result: MethodChannel.Result) {
        try {
            if (!isSdkInitialized) {
                result.error(Constants.ErrorCodes.SDK_NOT_INITIALIZED, "Muse SDK not initialized", null)
                return
            }
            
            if (isScanning) {
                result.error(Constants.ErrorCodes.ALREADY_SCANNING, "Device scan already in progress", null)
                return
            }
            
            val ok = museService.startScan()
            if (ok) {
                // MuseService already emits scan status event
                isScanning = true
                MuseLogger.i("Device scanning started successfully", TAG)
                result.success(true)
            } else {
                isScanning = false
                result.error(Constants.ErrorCodes.SCAN_START_ERROR, "Failed to start device scan", null)
            }
            
        } catch (e: Exception) {
            MuseLogger.e("Failed to start device scan", TAG, e)
            isScanning = false
            
            sendErrorEvent(Constants.EventTypes.SCAN_ERROR, "Failed to start device scan", e.message)
            result.error(Constants.ErrorCodes.SCAN_START_ERROR, "Failed to start device scan", e.message)
        }
    }
    
    /**
     * Stops the device scanning process.
     * Validates that scanning is active and delegates to MuseService for scan termination.
     * 
     * @param result The method channel result to return the scan stop status
     */
    private fun stopDeviceScan(result: MethodChannel.Result) {
        try {
            if (!isScanning) {
                result.error(Constants.ErrorCodes.NOT_SCANNING, "No device scan in progress", null)
                return
            }
            
            val ok = museService.stopScan()
            if (ok) {
                // MuseService already emits scan status event
                isScanning = false
                MuseLogger.i("Device scanning stopped successfully", TAG)
                result.success(true)
            } else {
                result.error(Constants.ErrorCodes.SCAN_STOP_ERROR, "Failed to stop device scan", null)
            }
            
        } catch (e: Exception) {
            MuseLogger.e("Failed to stop device scan", TAG, e)
            
            sendErrorEvent(Constants.EventTypes.SCAN_ERROR, "Failed to stop device scan", e.message)
            result.error(Constants.ErrorCodes.SCAN_STOP_ERROR, "Failed to stop device scan", e.message)
        }
    }
    
    // connectToDevice / disconnectFromDevice moved to MuseService
    
    /**
     * Starts data streaming for the specified device or all connected devices.
     * Delegates to executeDataStreamingOperation with enable=true.
     * 
     * @param deviceId The device ID to start streaming for, or null for all devices
     * @param result The method channel result to return the operation status
     */
    private fun startDataStreaming(deviceId: String?, result: MethodChannel.Result) {
        executeDataStreamingOperation(deviceId, result, true)
    }
    
    /**
     * Stops data streaming for the specified device or all connected devices.
     * Delegates to executeDataStreamingOperation with enable=false.
     * 
     * @param deviceId The device ID to stop streaming for, or null for all devices
     * @param result The method channel result to return the operation status
     */
    private fun stopDataStreaming(deviceId: String?, result: MethodChannel.Result) {
        executeDataStreamingOperation(deviceId, result, false)
    }
    
    /**
     * Executes data streaming operations (start/stop) for devices.
     * Handles both single device and all-device operations with proper validation.
     * 
     * @param deviceId The device ID to operate on, or null for all connected devices
     * @param result The method channel result to return the operation status
     * @param enable true to start streaming, false to stop streaming
     */
    private fun executeDataStreamingOperation(
        deviceId: String?,
        result: MethodChannel.Result,
        enable: Boolean
    ) {
        val operation = if (enable) Constants.Operations.START_DATA_STREAMING else Constants.Operations.STOP_DATA_STREAMING
        val action = if (enable) Constants.ScanStatus.STARTED else Constants.ScanStatus.STOPPED

        if (!ensurePermissionsBeforeOperation(operation, result)) return

        try {
            val muses = museManager.getMuses()
            if (deviceId == null) {
                val connected = muses.filter { it.connectionState == com.choosemuse.libmuse.ConnectionState.CONNECTED }
                if (connected.isEmpty()) {
                    result.error(Constants.ErrorCodes.NO_DEVICES, "No devices connected", null)
                    return
                }
                connected.forEach { it.enableDataTransmission(enable) }
                result.success(true)
                MuseLogger.d("Data streaming $action on ${connected.size} devices", TAG)
            } else {
                val device = muses.find { it.macAddress == deviceId }
                if (device == null) {
                    result.error(Constants.ErrorCodes.DEVICE_NOT_FOUND, "Device $deviceId not found", null)
                    return
                }
                if (device.connectionState != com.choosemuse.libmuse.ConnectionState.CONNECTED) {
                    result.error(Constants.ErrorCodes.DEVICE_NOT_CONNECTED, "Device $deviceId is not connected", null)
                    return
                }
                device.enableDataTransmission(enable)
                result.success(true)
                MuseLogger.d("Data streaming $action on device $deviceId", TAG)
            }
        } catch (e: Exception) {
            MuseLogger.e("Failed to $operation", TAG, e)
            result.error(Constants.ErrorCodes.STREAMING_ERROR, "Failed to $operation", e.message)
        }
    }
    
    /**
     * Ensures required permissions are granted before performing an operation.
     * Returns false and sends error if permissions are missing.
     * 
     * @param operation The operation being performed (for error context)
     * @param result The method channel result to send error to if permissions are missing
     * @return true if permissions are granted, false otherwise
     */
    private fun ensurePermissionsBeforeOperation(operation: String, result: MethodChannel.Result): Boolean {
        if (!hasRequiredPermissions()) {
            MuseLogger.w("Required permissions not granted for operation: $operation", TAG)
            result.error(Constants.ErrorCodes.PERMISSION_DENIED, "Required permissions not granted", null)
            return false
        }
        return true
    }
    
    // 4B.1: Device management helper functions
    
    /**
     * Gets an existing Muse device instance or creates a new one if it doesn't exist.
     * This is a deprecated method retained temporarily during migration to MuseService.
     * 
     * @param deviceId The device ID to get or create
     * @return The Muse device instance or null if not found/created
     */
    private fun getOrCreateDevice(deviceId: String): Muse? {
        return try {
            // Deprecated path; retained temporarily during migration
            val muses = museManager.getMuses()
            muses.find { it.macAddress == deviceId }
        } catch (e: Exception) {
            MuseLogger.e("Error getting/creating device for $deviceId", TAG, e)
            null
        }
    }
    
    /**
     * Gets an existing Muse device instance (null if not found).
     * This method is deprecated during migration to MuseService.
     * 
     * @param deviceId The device ID to get
     * @return Always returns null (deprecated method)
     */
    private fun getDevice(deviceId: String): Muse? = null // deprecated during migration
    
    /**
     * Cleans up a device instance, unregisters listeners, and removes from maps.
     * This method has been moved to MuseService during refactoring.
     * 
     * @param deviceId The device ID to cleanup
     */
    private fun cleanupDevice(deviceId: String) { /* moved to MuseService */ }
    
    /**
     * Sends disconnection event for a known device.
     * Builds device information and emits connection status event to Flutter.
     * 
     * @param deviceId The device ID that disconnected
     * @param muse The Muse device instance that disconnected
     */
    private fun sendDisconnectionEvent(deviceId: String, muse: Muse) {
        try {
            val deviceInfo = mapOf(
                "id" to muse.macAddress,
                "name" to (muse.getName() ?: Constants.Defaults.UNKNOWN),
                "address" to muse.macAddress,
                "connectionState" to Constants.ConnectionStates.DISCONNECTED,
                "model" to (muse.getModel()?.toString() ?: Constants.Defaults.UNKNOWN),
                "firmwareVersion" to Constants.Defaults.UNKNOWN
            )
            
            sendDeviceEvent(Constants.EventTypes.CONNECTION_STATUS, deviceInfo)
            
            MuseLogger.d("Disconnection event sent: DISCONNECTED for device ${muse.macAddress}", TAG)
        } catch (e: Exception) {
            MuseLogger.e("Failed to send disconnection event for device $deviceId", TAG, e)
        }
    }
    
    /**
     * Sends disconnection event for devices not in the instances map.
     * Creates a minimal device info map for unknown devices and emits connection status event.
     * 
     * @param deviceId The device ID that disconnected (unknown device)
     */
    private fun sendDisconnectionEventForUnknownDevice(deviceId: String) {
        try {
            val deviceInfo = mapOf(
                "id" to deviceId,
                "name" to Constants.Defaults.UNKNOWN,
                "address" to deviceId,
                "connectionState" to Constants.ConnectionStates.DISCONNECTED,
                "model" to Constants.Defaults.UNKNOWN,
                "firmwareVersion" to Constants.Defaults.UNKNOWN
            )
            
            sendDeviceEvent(Constants.EventTypes.CONNECTION_STATUS, deviceInfo)
            
            MuseLogger.d("Disconnection event sent for unknown device: $deviceId", TAG)
        } catch (e: Exception) {
            MuseLogger.e("Failed to send disconnection event for unknown device $deviceId", TAG, e)
        }
    }

    // 4B.2: Additional device instance pooling method
    
    /**
     * Gets an existing device instance or creates a new one if it doesn't exist.
     * This is the enhanced version for device pooling during migration.
     * 
     * @param deviceId The device ID to get or create
     * @return The Muse device instance or null if not found/created
     */
    private fun getOrCreateDeviceInstance(deviceId: String): Muse? {
        return try {
            val muses = museManager.getMuses()
            muses.find { it.macAddress == deviceId }
        } catch (e: Exception) {
            MuseLogger.e("Error getting/creating device instance for $deviceId", TAG, e)
            null
        }
    }

    // 4B.3: Device validation before operations
    
    /**
     * Validates that a device exists and is in a valid state for operations.
     * Checks device existence and connection state.
     * 
     * @param deviceId The device ID to validate
     * @return true if device is valid, false otherwise
     */
    private fun validateDevice(deviceId: String): Boolean {
        return try {
            val device = museManager.getMuses().find { it.macAddress == deviceId } ?: return false
            val state = device.connectionState
            val ok = state != com.choosemuse.libmuse.ConnectionState.DISCONNECTED
            if (!ok) MuseLogger.w("Device validation failed: $deviceId in invalid state: $state", TAG) else MuseLogger.d("Device validation passed for $deviceId", TAG)
            ok
        } catch (e: Exception) {
            MuseLogger.e("Device validation error for $deviceId", TAG, e)
            false
        }
    }
    
    /**
     * Validates device and returns appropriate error message if validation fails.
     * Sends error to method channel result if validation fails.
     * 
     * @param deviceId The device ID to validate
     * @param operation The operation being performed (for error context)
     * @param result The method channel result to send error to
     * @return true if validation passed, false if failed (error already sent)
     */
    private fun validateDeviceWithError(deviceId: String, operation: String, result: MethodChannel.Result): Boolean {
        if (!validateDevice(deviceId)) {
            val errorMessage = "Device validation failed for operation: $operation"
            MuseLogger.e("$errorMessage - Device ID: $deviceId", TAG)
            result.error(Constants.ErrorCodes.DEVICE_VALIDATION_FAILED, errorMessage, mapOf(
                "deviceId" to deviceId,
                "operation" to operation
            ))
            return false
        }
        return true
    }


    /**
     * Unregisters all listeners for a device and cleans up resources.
     * This method has been moved to MuseService during refactoring.
     * 
     * @param deviceId The device ID to unregister listeners for
     */
    private fun unregisterDeviceListeners(deviceId: String) { /* moved to MuseService */ }

    /**
     * Called when the activity is being destroyed.
     * Performs cleanup of MuseService and stops any active scanning.
     */
    override fun onDestroy() {
        super.onDestroy()
        try {
            museService.disconnect(null)
            if (isScanning) {
                museService.stopScan()
                isScanning = false
            }
            MuseLogger.d("MainActivity destroyed, requested service cleanup", TAG)
        } catch (_: Exception) { }
    }
}