package com.example.muse_app.bridge

import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import com.example.muse_app.config.Constants
import com.example.muse_app.permissions.PermissionManager
import com.example.muse_app.utils.DuxMuseLogger as MuseLogger
import com.example.muse_app.bridge.events.AppEvent
import com.example.muse_app.bridge.events.EventPayloadMapper
import com.example.muse_app.utils.MainThread

class FlutterBridge(
    private val messenger: BinaryMessenger,
    private val permissions: PermissionManager,
    private val callbacks: Callbacks
) {
    companion object { private const val TAG = "FlutterBridge" }

    interface Callbacks {
        fun initializeSdk(result: MethodChannel.Result)
        fun startDeviceScan(result: MethodChannel.Result)
        fun stopDeviceScan(result: MethodChannel.Result)
        fun connectDevice(deviceId: String?, result: MethodChannel.Result)
        fun disconnectDevice(deviceId: String?, result: MethodChannel.Result)
        fun startDataStream(deviceId: String?, result: MethodChannel.Result)
        fun stopDataStream(deviceId: String?, result: MethodChannel.Result)
        // Per-signal controls
        fun startEeg(deviceId: String?, result: MethodChannel.Result)
        fun stopEeg(deviceId: String?, result: MethodChannel.Result)
        fun startPpg(deviceId: String?, result: MethodChannel.Result)
        fun stopPpg(deviceId: String?, result: MethodChannel.Result)
        fun startFnir(deviceId: String?, result: MethodChannel.Result)
        fun stopFnir(deviceId: String?, result: MethodChannel.Result)
        // Quality measurement controls
        fun startEegQuality(deviceId: String?, result: MethodChannel.Result)
        fun stopEegQuality(deviceId: String?, result: MethodChannel.Result)
        fun startPpgQuality(deviceId: String?, result: MethodChannel.Result)
        fun stopPpgQuality(deviceId: String?, result: MethodChannel.Result)
        fun startFnirQuality(deviceId: String?, result: MethodChannel.Result)
        fun stopFnirQuality(deviceId: String?, result: MethodChannel.Result)
        fun startArtifacts(deviceId: String?, result: MethodChannel.Result)
        fun stopArtifacts(deviceId: String?, result: MethodChannel.Result)
        // EEG-derived data controls
        fun startHsiPrecision(deviceId: String?, result: MethodChannel.Result)
        fun stopHsiPrecision(deviceId: String?, result: MethodChannel.Result)
        fun startBandPowers(deviceId: String?, result: MethodChannel.Result)
        fun stopBandPowers(deviceId: String?, result: MethodChannel.Result)
        fun startEegDerived(deviceId: String?, result: MethodChannel.Result)
        fun stopEegDerived(deviceId: String?, result: MethodChannel.Result)
        fun getDeviceInfo(deviceId: String?, result: MethodChannel.Result)
        fun getAllDeviceInfo(result: MethodChannel.Result)
        // Preset management
        fun getSupportedPresets(deviceId: String?, result: MethodChannel.Result)
        fun getCurrentPreset(deviceId: String?, result: MethodChannel.Result)
        fun setPreset(deviceId: String?, presetName: String?, result: MethodChannel.Result)
    }

    private var methodChannel: MethodChannel? = null
    private var eventChannel: EventChannel? = null
    private var sink: EventChannel.EventSink? = null

    fun bind() {
        MuseLogger.d("Binding FlutterBridge", TAG)
        
        methodChannel = MethodChannel(messenger, Constants.Channels.METHODS).also { ch ->
            ch.setMethodCallHandler { call, result ->
                MuseLogger.d("Received method call: ${call.method}", TAG)
                try {
                    when (call.method) {
                        Constants.Methods.INITIALIZE_SDK -> {
                            MuseLogger.d("Calling initializeSdk", TAG)
                            callbacks.initializeSdk(result)
                        }
                        Constants.Methods.START_DEVICE_SCAN -> {
                            MuseLogger.d("Calling startDeviceScan", TAG)
                            callbacks.startDeviceScan(result)
                        }
                        Constants.Methods.STOP_DEVICE_SCAN -> {
                            MuseLogger.d("Calling stopDeviceScan", TAG)
                            callbacks.stopDeviceScan(result)
                        }
                        Constants.Methods.CONNECT_DEVICE -> {
                            val deviceId = call.argument<String>("deviceId")
                            MuseLogger.d("Calling connectDevice with ID: $deviceId", TAG)
                            callbacks.connectDevice(deviceId, result)
                        }
                        Constants.Methods.DISCONNECT_DEVICE -> {
                            val deviceId = call.argument<String>("deviceId")
                            MuseLogger.d("Calling disconnectDevice with ID: $deviceId", TAG)
                            callbacks.disconnectDevice(deviceId, result)
                        }
                        Constants.Methods.START_DATA_STREAM -> {
                            val deviceId = call.argument<String>("deviceId")
                            MuseLogger.d("Calling startDataStream with ID: $deviceId", TAG)
                            callbacks.startDataStream(deviceId, result)
                        }
                        Constants.Methods.STOP_DATA_STREAM -> {
                            val deviceId = call.argument<String>("deviceId")
                            MuseLogger.d("Calling stopDataStream with ID: $deviceId", TAG)
                            callbacks.stopDataStream(deviceId, result)
                        }
                        Constants.Methods.START_EEG -> {
                            val deviceId = call.argument<String>("deviceId")
                            MuseLogger.d("Calling startEeg with ID: $deviceId", TAG)
                            callbacks.startEeg(deviceId, result)
                        }
                        Constants.Methods.STOP_EEG -> {
                            val deviceId = call.argument<String>("deviceId")
                            MuseLogger.d("Calling stopEeg with ID: $deviceId", TAG)
                            callbacks.stopEeg(deviceId, result)
                        }
                        Constants.Methods.START_PPG -> {
                            val deviceId = call.argument<String>("deviceId")
                            MuseLogger.d("Calling startPpg with ID: $deviceId", TAG)
                            callbacks.startPpg(deviceId, result)
                        }
                        Constants.Methods.STOP_PPG -> {
                            val deviceId = call.argument<String>("deviceId")
                            MuseLogger.d("Calling stopPpg with ID: $deviceId", TAG)
                            callbacks.stopPpg(deviceId, result)
                        }
                        Constants.Methods.START_FNIR -> {
                            val deviceId = call.argument<String>("deviceId")
                            MuseLogger.d("Calling startFnir with ID: $deviceId", TAG)
                            callbacks.startFnir(deviceId, result)
                        }
                        Constants.Methods.STOP_FNIR -> {
                            val deviceId = call.argument<String>("deviceId")
                            MuseLogger.d("Calling stopFnir with ID: $deviceId", TAG)
                            callbacks.stopFnir(deviceId, result)
                        }
                        // Quality measurement controls
                        Constants.Methods.START_EEG_QUALITY -> {
                            val deviceId = call.argument<String>("deviceId")
                            MuseLogger.d("Calling startEegQuality with ID: $deviceId", TAG)
                            callbacks.startEegQuality(deviceId, result)
                        }
                        Constants.Methods.STOP_EEG_QUALITY -> {
                            val deviceId = call.argument<String>("deviceId")
                            MuseLogger.d("Calling stopEegQuality with ID: $deviceId", TAG)
                            callbacks.stopEegQuality(deviceId, result)
                        }
                        Constants.Methods.START_PPG_QUALITY -> {
                            val deviceId = call.argument<String>("deviceId")
                            MuseLogger.d("Calling startPpgQuality with ID: $deviceId", TAG)
                            callbacks.startPpgQuality(deviceId, result)
                        }
                        Constants.Methods.STOP_PPG_QUALITY -> {
                            val deviceId = call.argument<String>("deviceId")
                            MuseLogger.d("Calling stopPpgQuality with ID: $deviceId", TAG)
                            callbacks.stopPpgQuality(deviceId, result)
                        }
                        Constants.Methods.START_FNIR_QUALITY -> {
                            val deviceId = call.argument<String>("deviceId")
                            MuseLogger.d("Calling startFnirQuality with ID: $deviceId", TAG)
                            callbacks.startFnirQuality(deviceId, result)
                        }
                        Constants.Methods.STOP_FNIR_QUALITY -> {
                            val deviceId = call.argument<String>("deviceId")
                            MuseLogger.d("Calling stopFnirQuality with ID: $deviceId", TAG)
                            callbacks.stopFnirQuality(deviceId, result)
                        }
                        Constants.Methods.START_ARTIFACTS -> {
                            val deviceId = call.argument<String>("deviceId")
                            MuseLogger.d("Calling startArtifacts with ID: $deviceId", TAG)
                            callbacks.startArtifacts(deviceId, result)
                        }
                        Constants.Methods.STOP_ARTIFACTS -> {
                            val deviceId = call.argument<String>("deviceId")
                            MuseLogger.d("Calling stopArtifacts with ID: $deviceId", TAG)
                            callbacks.stopArtifacts(deviceId, result)
                        }
                        // EEG-derived data controls
                        Constants.Methods.START_HSI_PRECISION -> {
                            val deviceId = call.argument<String>("deviceId")
                            MuseLogger.d("Calling startHsiPrecision with ID: $deviceId", TAG)
                            callbacks.startHsiPrecision(deviceId, result)
                        }
                        Constants.Methods.STOP_HSI_PRECISION -> {
                            val deviceId = call.argument<String>("deviceId")
                            MuseLogger.d("Calling stopHsiPrecision with ID: $deviceId", TAG)
                            callbacks.stopHsiPrecision(deviceId, result)
                        }
                        Constants.Methods.START_BAND_POWERS -> {
                            val deviceId = call.argument<String>("deviceId")
                            MuseLogger.d("Calling startBandPowers with ID: $deviceId", TAG)
                            callbacks.startBandPowers(deviceId, result)
                        }
                        Constants.Methods.STOP_BAND_POWERS -> {
                            val deviceId = call.argument<String>("deviceId")
                            MuseLogger.d("Calling stopBandPowers with ID: $deviceId", TAG)
                            callbacks.stopBandPowers(deviceId, result)
                        }
                        Constants.Methods.START_EEG_DERIVED -> {
                            val deviceId = call.argument<String>("deviceId")
                            MuseLogger.d("Calling startEegDerived with ID: $deviceId", TAG)
                            callbacks.startEegDerived(deviceId, result)
                        }
                        Constants.Methods.STOP_EEG_DERIVED -> {
                            val deviceId = call.argument<String>("deviceId")
                            MuseLogger.d("Calling stopEegDerived with ID: $deviceId", TAG)
                            callbacks.stopEegDerived(deviceId, result)
                        }
                        Constants.Methods.GET_DEVICE_INFO -> {
                            val deviceId = call.argument<String>("deviceId")
                            MuseLogger.d("Calling getDeviceInfo with ID: $deviceId", TAG)
                            callbacks.getDeviceInfo(deviceId, result)
                        }
                        Constants.Methods.GET_ALL_DEVICE_INFO -> {
                            MuseLogger.d("Calling getAllDeviceInfo", TAG)
                            callbacks.getAllDeviceInfo(result)
                        }
                        Constants.Methods.GET_SUPPORTED_PRESETS -> {
                            val deviceId = call.argument<String>("deviceId")
                            MuseLogger.d("Calling getSupportedPresets with ID: $deviceId", TAG)
                            callbacks.getSupportedPresets(deviceId, result)
                        }
                        Constants.Methods.GET_CURRENT_PRESET -> {
                            val deviceId = call.argument<String>("deviceId")
                            MuseLogger.d("Calling getCurrentPreset with ID: $deviceId", TAG)
                            callbacks.getCurrentPreset(deviceId, result)
                        }
                        Constants.Methods.SET_PRESET -> {
                            val deviceId = call.argument<String>("deviceId")
                            val presetName = call.argument<String>("presetName")
                            MuseLogger.d("Calling setPreset with ID: $deviceId, preset: $presetName", TAG)
                            callbacks.setPreset(deviceId, presetName, result)
                        }
                        else -> {
                            MuseLogger.w("Method not implemented: ${call.method}", TAG)
                            result.notImplemented()
                        }
                    }
                } catch (e: Exception) {
                    MuseLogger.e("Error handling method call: ${call.method}", TAG, e)
                    result.error("EXCEPTION", "Error handling method call", e.message)
                }
            }
        }

        eventChannel = EventChannel(messenger, Constants.Channels.EVENTS).also { ch ->
            ch.setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    MuseLogger.d("EventChannel onListen called", TAG)
                    sink = events
                    try {
                        // Report current permission status immediately
                        val status = permissions.permissionsStatus()
                        val allGranted = status.values.all { it }
                        MuseLogger.d("Permission status: $status, allGranted: $allGranted", TAG)
                        emit(AppEvent.PermissionStatus(allGranted = allGranted, permissions = status))
                    } catch (e: Exception) {
                        MuseLogger.e("Error reporting permission status", TAG, e)
                    }
                }
                override fun onCancel(arguments: Any?) {
                    MuseLogger.d("EventChannel onCancel called", TAG)
                    sink = null
                }
            })
        }
        
        MuseLogger.d("FlutterBridge binding complete", TAG)
    }

    fun emit(type: String, data: Map<String, Any>) {
        try {
            MuseLogger.d("Emitting event: $type with data: $data", TAG)
            val payload = mapOf("type" to type, "data" to data)
            MainThread.post { sink?.success(payload) }
        } catch (e: Exception) {
            MuseLogger.e("Error emitting event: $type", TAG, e)
        }
    }

    fun emit(event: AppEvent) {
        val (type, data) = EventPayloadMapper.toTypeAndPayload(event)
        emit(type, data)
    }
}
