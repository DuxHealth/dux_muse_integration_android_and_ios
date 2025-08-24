package com.example.muse_app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.EventChannel

import com.choosemuse.libmuse.MuseManagerAndroid

class MainActivity : FlutterActivity() {
    
    companion object {
        private const val METHOD_CHANNEL_NAME = "muse_methods"
        private const val EVENT_CHANNEL_NAME = "muse_events"
    }
    
    private lateinit var methodChannel: MethodChannel
    private lateinit var eventChannel: EventChannel
    
    // Muse SDK Components
    private lateinit var museManager: MuseManagerAndroid
    private var isScanning = false
    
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
                else -> {
                    result.notImplemented()
                }
            }
        }
        
        // Set up EventChannel for real-time data
        eventChannel = EventChannel(flutterEngine.dartExecutor.binaryMessenger, EVENT_CHANNEL_NAME)
        eventChannel.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                // Handle stream start
            }
            
            override fun onCancel(arguments: Any?) {
                // Handle stream cancel
            }
        })
    }
    
    private fun initializeMuseSDK(result: MethodChannel.Result) {
        try {
            museManager = MuseManagerAndroid.getInstance()
            result.success(true)
        } catch (e: Exception) {
            result.error("SDK_INIT_ERROR", "Failed to initialize Muse SDK", e.message)
        }
    }
    
    private fun startDeviceScan(result: MethodChannel.Result) {
        try {
            if (!isScanning) {
                museManager.startListening()
                isScanning = true
            }
            result.success(emptyList<Map<String, Any>>())
        } catch (e: Exception) {
            result.error("SCAN_ERROR", "Failed to start device scan", e.message)
        }
    }
    
    private fun stopDeviceScan(result: MethodChannel.Result) {
        try {
            if (isScanning) {
                museManager.stopListening()
                isScanning = false
            }
            result.success(true)
        } catch (e: Exception) {
            result.error("SCAN_ERROR", "Failed to stop device scan", e.message)
        }
    }
}