package com.example.muse_app.bridge

import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import com.example.muse_app.config.Constants
import com.example.muse_app.permissions.PermissionManager
import android.util.Log
import com.example.muse_app.utils.MainThread

class FlutterBridge(
    private val messenger: BinaryMessenger,
    private val permissions: PermissionManager,
    private val callbacks: Callbacks
) {
    companion object {
        private const val TAG = "FlutterBridge"
    }

    interface Callbacks {
        fun initializeSdk(result: MethodChannel.Result)
        fun startDeviceScan(result: MethodChannel.Result)
        fun stopDeviceScan(result: MethodChannel.Result)
        fun connectDevice(deviceId: String?, result: MethodChannel.Result)
        fun disconnectDevice(deviceId: String?, result: MethodChannel.Result)
        fun startDataStream(deviceId: String?, result: MethodChannel.Result)
        fun stopDataStream(deviceId: String?, result: MethodChannel.Result)
    }

    private var methodChannel: MethodChannel? = null
    private var eventChannel: EventChannel? = null
    private var sink: EventChannel.EventSink? = null

    fun bind() {
        Log.d(TAG, "Binding FlutterBridge")
        
        methodChannel = MethodChannel(messenger, Constants.Channels.METHODS).also { ch ->
            ch.setMethodCallHandler { call, result ->
                Log.d(TAG, "Received method call: ${call.method}")
                try {
                    when (call.method) {
                        Constants.Methods.INITIALIZE_SDK -> {
                            Log.d(TAG, "Calling initializeSdk")
                            callbacks.initializeSdk(result)
                        }
                        Constants.Methods.SCAN_DEVICES,
                        Constants.Methods.START_DEVICE_SCAN -> {
                            Log.d(TAG, "Calling startDeviceScan")
                            callbacks.startDeviceScan(result)
                        }
                        Constants.Methods.STOP_SCAN,
                        Constants.Methods.STOP_DEVICE_SCAN -> {
                            Log.d(TAG, "Calling stopDeviceScan")
                            callbacks.stopDeviceScan(result)
                        }
                        Constants.Methods.CONNECT_DEVICE -> {
                            val deviceId = call.argument<String>("deviceId")
                            Log.d(TAG, "Calling connectDevice with ID: $deviceId")
                            callbacks.connectDevice(deviceId, result)
                        }
                        Constants.Methods.DISCONNECT_DEVICE -> {
                            val deviceId = call.argument<String>("deviceId")
                            Log.d(TAG, "Calling disconnectDevice with ID: $deviceId")
                            callbacks.disconnectDevice(deviceId, result)
                        }
                        Constants.Methods.START_DATA_STREAM -> {
                            val deviceId = call.argument<String>("deviceId")
                            Log.d(TAG, "Calling startDataStream with ID: $deviceId")
                            callbacks.startDataStream(deviceId, result)
                        }
                        Constants.Methods.STOP_DATA_STREAM -> {
                            val deviceId = call.argument<String>("deviceId")
                            Log.d(TAG, "Calling stopDataStream with ID: $deviceId")
                            callbacks.stopDataStream(deviceId, result)
                        }
                        else -> {
                            Log.w(TAG, "Method not implemented: ${call.method}")
                            result.notImplemented()
                        }
                    }
                } catch (e: Exception) {
                    Log.e(TAG, "Error handling method call: ${call.method}", e)
                    result.error("EXCEPTION", "Error handling method call", e.message)
                }
            }
        }

        eventChannel = EventChannel(messenger, Constants.Channels.EVENTS).also { ch ->
            ch.setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    Log.d(TAG, "EventChannel onListen called")
                    sink = events
                    try {
                        // Report current permission status immediately
                        val status = permissions.permissionsStatus()
                        val allGranted = status.values.all { it }
                        Log.d(TAG, "Permission status: $status, allGranted: $allGranted")
                        emit(Constants.EventTypes.PERMISSION_STATUS, mapOf(
                            "status" to if (allGranted) Constants.Status.GRANTED else Constants.Status.DENIED,
                            "permissions" to status,
                            "allGranted" to allGranted
                        ))
                    } catch (e: Exception) {
                        Log.e(TAG, "Error reporting permission status", e)
                    }
                }
                override fun onCancel(arguments: Any?) {
                    Log.d(TAG, "EventChannel onCancel called")
                    sink = null
                }
            })
        }
        
        Log.d(TAG, "FlutterBridge binding complete")
    }

    fun emit(type: String, data: Map<String, Any>) {
        try {
            Log.d(TAG, "Emitting event: $type with data: $data")
            val payload = mapOf("type" to type, "data" to data)
            MainThread.post { sink?.success(payload) }
        } catch (e: Exception) {
            Log.e(TAG, "Error emitting event: $type", e)
        }
    }
}
