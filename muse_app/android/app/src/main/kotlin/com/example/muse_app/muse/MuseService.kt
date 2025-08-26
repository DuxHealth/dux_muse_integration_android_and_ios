package com.example.muse_app.muse

import android.content.Context
import com.choosemuse.libmuse.Muse
import com.choosemuse.libmuse.MuseListener
import com.choosemuse.libmuse.MuseManagerAndroid
import com.example.muse_app.config.Constants
import com.example.muse_app.muse.listeners.ConnectionListenerFactory
import com.example.muse_app.muse.listeners.ErrorListenerFactory
import com.example.muse_app.utils.MuseLogger

class MuseService(
    private val context: Context,
    private val emitter: EventEmitter
) {

    interface EventEmitter {
        fun emit(type: String, data: Map<String, Any>)
    }

    companion object { private const val TAG = "MuseService" }

    private lateinit var museManager: MuseManagerAndroid
    private val deviceRegistry = DeviceRegistry()
    private var isInitialized: Boolean = false
    private var isScanning: Boolean = false
    
    // Listener instances per device (for future connect/disconnect steps)
    private val connectionListeners = mutableMapOf<String, com.choosemuse.libmuse.MuseConnectionListener>()
    private val errorListeners = mutableMapOf<String, com.choosemuse.libmuse.MuseErrorListener>()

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
            if (isScanning) {
                museManager.stopListening()
                isScanning = false
            }
        } catch (e: Exception) {
            MuseLogger.e("Error during MuseService dispose", TAG, e)
        }
    }

    private fun emitScanStatus(status: String, message: String) {
        emitter.emit(Constants.EventTypes.SCAN_STATUS, mapOf(
            "status" to status,
            "timestamp" to System.currentTimeMillis(),
            "message" to message
        ))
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
        val errorData = mutableMapOf<String, Any>("error" to error)
        details?.let { errorData["details"] = it }
        emitter.emit(type, errorData)
    }

    private val museListener = object : MuseListener() {
        override fun museListChanged() {
            try {
                val devices = museManager.getMuses()
                val deviceList = devices.map { muse -> DeviceInfoMapper.build(muse, includeExtendedInfo = true) }
                emitDiscovery(deviceList)
                MuseLogger.d("Device discovery event sent: ${deviceList.size} devices found", TAG)
            } catch (e: Exception) {
                MuseLogger.e("Error processing device discovery", TAG, e)
                emitError(Constants.EventTypes.DISCOVERY_ERROR, "Failed to process device discovery", e.message)
            }
        }
    }

    // DeviceInfoMapper now provides the mapping
}


