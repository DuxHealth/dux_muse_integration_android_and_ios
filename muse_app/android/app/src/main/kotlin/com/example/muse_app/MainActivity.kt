package com.example.muse_app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.EventChannel
import android.util.Log
import com.choosemuse.libmuse.Muse
import com.choosemuse.libmuse.MuseManager
import com.choosemuse.libmuse.MuseManagerAndroid
import com.choosemuse.libmuse.MuseListener
import com.choosemuse.libmuse.MuseConnectionListener
import com.choosemuse.libmuse.MuseDataListener
import com.choosemuse.libmuse.MuseErrorListener
import com.choosemuse.libmuse.ConnectionState
import com.choosemuse.libmuse.MuseDataPacket
import com.choosemuse.libmuse.MuseArtifactPacket
import com.choosemuse.libmuse.MuseConnectionPacket
import com.choosemuse.libmuse.MuseConfiguration
import com.choosemuse.libmuse.MuseVersion
import com.choosemuse.libmuse.MuseModel
import android.Manifest
import android.content.pm.PackageManager
import android.os.Build
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import java.util.concurrent.Executors
import java.util.concurrent.ScheduledExecutorService
import java.util.concurrent.TimeUnit

class MainActivity : FlutterActivity() {
    
    // Muse SDK Components
    private lateinit var museManager: MuseManager
    private var currentMuse: Muse? = null
    private var isScanning = false
    
    // Executor for background operations
    private val executor: ScheduledExecutorService = Executors.newScheduledThreadPool(1)
    
    // Permission request codes
    companion object {
        private const val TAG = "MainActivity"
        private const val METHOD_CHANNEL_NAME = "muse_methods"
        private const val EVENT_CHANNEL_NAME = "muse_events"
        private const val PERMISSION_REQUEST_CODE = 1001
    }
    
    // Required permissions
    private val REQUIRED_PERMISSIONS = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
        arrayOf(
            Manifest.permission.BLUETOOTH_CONNECT,
            Manifest.permission.BLUETOOTH_SCAN,
            Manifest.permission.ACCESS_FINE_LOCATION
        )
    } else {
        arrayOf(
            Manifest.permission.BLUETOOTH,
            Manifest.permission.BLUETOOTH_ADMIN,
            Manifest.permission.ACCESS_FINE_LOCATION
        )
    }
    
    // Platform Channels
    private lateinit var methodChannel: MethodChannel
    private lateinit var eventChannel: EventChannel
    
    // Event Stream Controllers
    private var deviceDiscoverySink: EventChannel.EventSink? = null
    private var connectionStatusSink: EventChannel.EventSink? = null
    private var eegDataSink: EventChannel.EventSink? = null
    private var errorEventsSink: EventChannel.EventSink? = null
    
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        
        // Set up MethodChannel for commands
        methodChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, METHOD_CHANNEL_NAME)
        methodChannel.setMethodCallHandler { call, result ->
            handleMethodCall(call, result)
        }
        
        // Set up EventChannel for real-time data
        eventChannel = EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL_NAME)
        eventChannel.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                Log.d(TAG, "EventChannel onListen: $arguments")
                when (arguments as String?) {
                    "deviceDiscovery" -> deviceDiscoverySink = events
                    "connectionStatus" -> connectionStatusSink = events
                    "eegData" -> eegDataSink = events
                    "errorEvents" -> errorEventsSink = events
                    else -> Log.w(TAG, "Unknown event stream: $arguments")
                }
            }
            
            override fun onCancel(arguments: Any?) {
                Log.d(TAG, "EventChannel onCancel: $arguments")
                when (arguments as String?) {
                    "deviceDiscovery" -> deviceDiscoverySink = null
                    "connectionStatus" -> connectionStatusSink = null
                    "eegData" -> eegDataSink = null
                    "errorEvents" -> errorEventsSink = null
                }
            }
        })
        
        Log.d(TAG, "Platform channels configured successfully")
    }
    
    private fun handleMethodCall(call: MethodChannel.MethodCall, result: MethodChannel.Result) {
        Log.d(TAG, "Method call: ${call.method}")
        
        when (call.method) {
            "initializeSDK" -> {
                Log.d(TAG, "initializeSDK called")
                initializeMuseSDK(result)
            }
            "scanDevices" -> {
                Log.d(TAG, "scanDevices called")
                if (checkPermissions()) {
                    startDeviceScan(result)
                } else {
                    requestPermissions(result)
                }
            }
            "stopScan" -> {
                Log.d(TAG, "stopScan called")
                stopDeviceScan(result)
            }
            "connectDevice" -> {
                val deviceId = call.argument<String>("deviceId")
                Log.d(TAG, "connectDevice called with deviceId: $deviceId")
                if (deviceId != null) {
                    connectToDevice(deviceId, result)
                } else {
                    result.error("INVALID_ARGUMENT", "deviceId is required", null)
                }
            }
            "disconnectDevice" -> {
                Log.d(TAG, "disconnectDevice called")
                disconnectFromDevice(result)
            }
            "startDataStream" -> {
                Log.d(TAG, "startDataStream called")
                startDataStreaming(result)
            }
            "stopDataStream" -> {
                Log.d(TAG, "stopDataStream called")
                stopDataStreaming(result)
            }
            else -> {
                Log.w(TAG, "Unknown method: ${call.method}")
                result.error("UNKNOWN_METHOD", "Method ${call.method} not implemented", null)
            }
        }
    }
    
    override fun onDestroy() {
        super.onDestroy()
        Log.d(TAG, "MainActivity destroyed, cleaning up platform channels")
        
        // Stop scanning if active
        if (isScanning) {
            try {
                museManager.stopListening()
            } catch (e: Exception) {
                Log.e(TAG, "Error stopping scan on destroy", e)
            }
        }
        
        // Disconnect current device
        currentMuse?.let { muse ->
            try {
                muse.disconnect()
            } catch (e: Exception) {
                Log.e(TAG, "Error disconnecting device on destroy", e)
            }
        }
        
        // Shutdown executor
        executor.shutdown()
        
        // Clean up event sinks
        deviceDiscoverySink = null
        connectionStatusSink = null
        eegDataSink = null
        errorEventsSink = null
    }

    private fun initializeMuseSDK(result: MethodChannel.Result) {
        try {
            museManager = MuseManagerAndroid.getInstance()
            museManager.setMuseListener(createMuseListener())
            Log.d(TAG, "Muse SDK initialized successfully")
            result.success(true)
        } catch (e: Exception) {
            Log.e(TAG, "Failed to initialize Muse SDK", e)
            sendError("SDK initialization failed: ${e.message}")
            result.success(false)
        }
    }
    
    private fun checkPermissions(): Boolean {
        return REQUIRED_PERMISSIONS.all { permission ->
            ContextCompat.checkSelfPermission(this, permission) == PackageManager.PERMISSION_GRANTED
        }
    }
    
    private fun requestPermissions(result: MethodChannel.Result) {
        ActivityCompat.requestPermissions(this, REQUIRED_PERMISSIONS, PERMISSION_REQUEST_CODE)
        // Store result to call later when permissions are granted
        result.success(false)
    }
    
    private fun startDeviceScan(result: MethodChannel.Result) {
        if (isScanning) {
            result.success(emptyList<Map<String, Any>>())
            return
        }
        
        try {
            isScanning = true
            museManager.startListening()
            Log.d(TAG, "Device scan started")
            result.success(emptyList<Map<String, Any>>()) // Will be populated via events
        } catch (e: Exception) {
            Log.e(TAG, "Failed to start device scan", e)
            isScanning = false
            sendError("Failed to start device scan: ${e.message}")
            result.success(emptyList<Map<String, Any>>())
        }
    }
    
    private fun stopDeviceScan(result: MethodChannel.Result) {
        try {
            isScanning = false
            museManager.stopListening()
            Log.d(TAG, "Device scan stopped")
            result.success(true)
        } catch (e: Exception) {
            Log.e(TAG, "Failed to stop device scan", e)
            sendError("Failed to stop device scan: ${e.message}")
            result.success(false)
        }
    }
    
    private fun connectToDevice(deviceId: String, result: MethodChannel.Result) {
        try {
            val muses = museManager.muses
            val targetMuse = muses.find { it.macAddress == deviceId }
            
            if (targetMuse != null) {
                currentMuse = targetMuse
                targetMuse.registerConnectionListener(createConnectionListener())
                targetMuse.registerDataListener(createDataListener())
                targetMuse.registerErrorListener(createErrorListener())
                targetMuse.connect()
                
                // Start execute loop for connection management
                executor.scheduleAtFixedRate({
                    targetMuse.execute()
                }, 0, 20, TimeUnit.MILLISECONDS)
                
                Log.d(TAG, "Connection initiated to device: $deviceId")
                result.success(true)
            } else {
                Log.w(TAG, "Device not found: $deviceId")
                result.error("DEVICE_NOT_FOUND", "Device with ID $deviceId not found", null)
            }
        } catch (e: Exception) {
            Log.e(TAG, "Failed to connect to device", e)
            sendError("Failed to connect to device: ${e.message}")
            result.success(false)
        }
    }
    
    private fun disconnectFromDevice(result: MethodChannel.Result) {
        try {
            currentMuse?.let { muse ->
                muse.disconnect()
                currentMuse = null
                Log.d(TAG, "Device disconnected")
                result.success(true)
            } ?: run {
                Log.w(TAG, "No device connected")
                result.success(false)
            }
        } catch (e: Exception) {
            Log.e(TAG, "Failed to disconnect device", e)
            sendError("Failed to disconnect device: ${e.message}")
            result.success(false)
        }
    }
    
    private fun startDataStreaming(result: MethodChannel.Result) {
        try {
            currentMuse?.let { muse ->
                muse.startTransmission()
                Log.d(TAG, "Data streaming started")
                result.success(true)
            } ?: run {
                Log.w(TAG, "No device connected")
                result.error("NO_DEVICE", "No device connected", null)
            }
        } catch (e: Exception) {
            Log.e(TAG, "Failed to start data streaming", e)
            sendError("Failed to start data streaming: ${e.message}")
            result.success(false)
        }
    }
    
    private fun stopDataStreaming(result: MethodChannel.Result) {
        try {
            currentMuse?.let { muse ->
                muse.stopTransmission()
                Log.d(TAG, "Data streaming stopped")
                result.success(true)
            } ?: run {
                Log.w(TAG, "No device connected")
                result.success(false)
            }
        } catch (e: Exception) {
            Log.e(TAG, "Failed to stop data streaming", e)
            sendError("Failed to stop data streaming: ${e.message}")
            result.success(false)
        }
    }

    private fun createMuseListener(): MuseListener {
        return object : MuseListener {
            override fun museListChanged() {
                val muses = museManager.muses
                Log.d(TAG, "Muse list changed, found ${muses.size} devices")
                
                val deviceList = muses.map { muse ->
                    mapOf(
                        "id" to muse.macAddress,
                        "name" to muse.name,
                        "address" to muse.macAddress,
                        "isConnected" to (muse.connectionState == ConnectionState.CONNECTED),
                        "rssi" to 0, // RSSI not directly available in Muse SDK
                        "model" to muse.model.toString(),
                        "firmwareVersion" to muse.version?.toString()
                    )
                }
                
                deviceDiscoverySink?.success(deviceList)
            }
        }
    }
    
    private fun createConnectionListener(): MuseConnectionListener {
        return object : MuseConnectionListener {
            override fun receiveMuseConnectionPacket(packet: MuseConnectionPacket, muse: Muse?) {
                val status = mapOf(
                    "connectionState" to when (packet.currentConnectionState) {
                        ConnectionState.DISCONNECTED -> "disconnected"
                        ConnectionState.CONNECTING -> "connecting"
                        ConnectionState.CONNECTED -> "connected"
                        ConnectionState.STREAMING -> "streaming"
                        else -> "error"
                    },
                    "deviceId" to muse?.macAddress,
                    "deviceName" to muse?.name,
                    "errorMessage" to null,
                    "timestamp" to System.currentTimeMillis()
                )
                
                connectionStatusSink?.success(status)
                Log.d(TAG, "Connection state changed: ${packet.currentConnectionState}")
            }
        }
    }
    
    private fun createDataListener(): MuseDataListener {
        return object : MuseDataListener {
            override fun receiveMuseDataPacket(packet: MuseDataPacket, muse: Muse?) {
                val eegData = mapOf(
                    "timestamp" to System.currentTimeMillis(),
                    "eegData" to listOf(
                        packet.values[MuseDataPacket.EEG1] ?: 0.0,
                        packet.values[MuseDataPacket.EEG2] ?: 0.0,
                        packet.values[MuseDataPacket.EEG3] ?: 0.0,
                        packet.values[MuseDataPacket.EEG4] ?: 0.0
                    ),
                    "accelerometerData" to listOf(
                        packet.values[MuseDataPacket.ACCELEROMETER_X] ?: 0.0,
                        packet.values[MuseDataPacket.ACCELEROMETER_Y] ?: 0.0,
                        packet.values[MuseDataPacket.ACCELEROMETER_Z] ?: 0.0
                    ),
                    "batteryLevel" to packet.values[MuseDataPacket.BATTERY] ?: 0.0,
                    "isArtifact" to false
                )
                
                eegDataSink?.success(eegData)
            }
            
            override fun receiveMuseArtifactPacket(packet: MuseArtifactPacket, muse: Muse?) {
                // Handle artifact packets if needed
            }
        }
    }
    
    private fun createErrorListener(): MuseErrorListener {
        return object : MuseErrorListener {
            override fun receiveMuseErrorPacket(packet: com.choosemuse.libmuse.MuseErrorPacket, muse: Muse?) {
                val errorMessage = "Muse error: ${packet.errorType}"
                Log.e(TAG, errorMessage)
                sendError(errorMessage)
            }
            
            override fun receiveMuseError(error: com.choosemuse.libmuse.MuseError) {
                val errorMessage = "Muse error: ${error.errorType} - ${error.errorMessage}"
                Log.e(TAG, errorMessage)
                sendError(errorMessage)
            }
        }
    }
    
    private fun sendError(message: String) {
        errorEventsSink?.success(message)
    }