package com.example.muse_app.muse

import com.choosemuse.libmuse.Muse
import com.example.muse_app.config.Constants
import com.example.muse_app.config.PresetsConfig

/**
 * Object responsible for mapping Muse device instances to device information maps.
 * Provides utilities for building device information in various formats for Flutter communication.
 */
object DeviceInfoMapper {
    /**
     * Builds basic device information map from a Muse device instance.
     * 
     * @param muse The Muse device instance to map
     * @param includeExtendedInfo Whether to include extended device information
     * @return Map containing device information
     */
    fun build(muse: Muse, includeExtendedInfo: Boolean = false): Map<String, Any> {
        val baseInfo = mapOf(
            "id" to muse.macAddress,
            "name" to (muse.getName() ?: Constants.Defaults.UNKNOWN),
            "address" to muse.macAddress,
            "connectionState" to muse.getConnectionState().toString(),
            "model" to (muse.getModel()?.toString() ?: Constants.Defaults.UNKNOWN),
            "firmwareVersion" to Constants.Defaults.UNKNOWN
        )
        return if (includeExtendedInfo) {
            baseInfo + mapOf(
                "isConnected" to (muse.getConnectionState() == com.choosemuse.libmuse.ConnectionState.CONNECTED),
                "rssi" to Constants.Defaults.DEFAULT_RSSI,
                "batteryLevel" to Constants.Defaults.UNKNOWN,
                "lastSeen" to System.currentTimeMillis(),
                "isPaired" to false
            )
        } else {
            baseInfo
        }
    }

    /**
     * Builds comprehensive device information with all required fields for the Device Info API.
     * Includes firmware information, configuration details, and battery level if available.
     * 
     * @param muse The Muse device instance to map
     * @param batterySnapshot Optional battery level snapshot
     * @return Map containing comprehensive device information
     */
    fun buildComprehensive(muse: Muse, batterySnapshot: Double? = null): Map<String, Any> {
        val model = muse.getModel()
        val family = when (model) {
            com.choosemuse.libmuse.MuseModel.MU_02 -> "Muse 2"
            com.choosemuse.libmuse.MuseModel.MU_03 -> "Muse 2 2018"
            com.choosemuse.libmuse.MuseModel.MU_06 -> "Muse 2 Gen 3"
            else -> "Unknown"
        }
        
        val eegChannels = when (model) {
            com.choosemuse.libmuse.MuseModel.MS_03 -> listOf("EEG1", "EEG2", "EEG3", "EEG4", "AUX1", "AUX2", "AUX3", "AUX4")
            else -> listOf("EEG1", "EEG2", "EEG3", "EEG4", "AUX_LEFT", "AUX_RIGHT")
        }

        val baseInfo = mapOf(
            "deviceId" to muse.macAddress,
            "name" to (muse.getName() ?: Constants.Defaults.UNKNOWN),
            "model" to (model?.toString() ?: Constants.Defaults.UNKNOWN),
            "family" to family,
            "connectionState" to muse.getConnectionState().toString(),
            "eegChannels" to eegChannels
        )

        // Add firmware information if available
        val firmwareInfo = mutableMapOf<String, Any>()
        try {
            val version = muse.museVersion
            if (version != null) {
                firmwareInfo["firmwareVersion"] = version.getFirmwareVersion() ?: Constants.Defaults.UNKNOWN
                firmwareInfo["firmwareBuild"] = version.getFirmwareBuildNumber() ?: Constants.Defaults.UNKNOWN
                firmwareInfo["firmwareType"] = version.getFirmwareType() ?: Constants.Defaults.UNKNOWN
            }
        } catch (e: Exception) {
            // Firmware info not available
        }

        // Add configuration information if available
        val configInfo = mutableMapOf<String, Any>()
        try {
            val config = muse.museConfiguration
            if (config != null) {
                config.getSerialNumber()?.let { configInfo["serialNumber"] = it }
                config.getAfeGain()?.let { configInfo["gain"] = it.toDouble() }
                
                // Extract sampling frequency from current preset
                val currentPreset = config.preset?.name
                if (currentPreset != null) {
                    val samplingFreq = PresetsConfig.getSamplingFrequency(currentPreset)
                    samplingFreq?.let { configInfo["samplingFrequencyHz"] = it }
                }
                
                // Try to get battery percent from configuration first, fallback to snapshot
                val configBattery = config.getBatteryPercentRemaining()
                if (configBattery != null) {
                    configInfo["batteryPercent"] = configBattery
                } else if (batterySnapshot != null) {
                    configInfo["batteryPercent"] = batterySnapshot
                }
            }
        } catch (e: Exception) {
            // Configuration not available, try snapshot
            if (batterySnapshot != null) {
                configInfo["batteryPercent"] = batterySnapshot
            }
        }

        // Add fallback sampling frequency if not found in preset
        if (!configInfo.containsKey("samplingFrequencyHz")) {
            configInfo["samplingFrequencyHz"] = Constants.Defaults.DEFAULT_SAMPLING_FREQUENCY
        }

        return baseInfo + firmwareInfo + configInfo
    }
}


