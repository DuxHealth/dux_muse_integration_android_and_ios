package com.example.muse_app.muse

import android.util.Log
import com.choosemuse.libmuse.Muse
import com.choosemuse.libmuse.MuseManagerAndroid

class DeviceRegistry {

    companion object { private const val TAG = "DeviceRegistry" }

    private val deviceInstances = mutableMapOf<String, Muse>()
    private var museManager: MuseManagerAndroid? = null

    fun setMuseManager(manager: MuseManagerAndroid) {
        museManager = manager
    }

    fun get(deviceId: String): Muse? = deviceInstances[deviceId]

    fun put(deviceId: String, muse: Muse) {
        deviceInstances[deviceId] = muse
    }

    fun remove(deviceId: String): Muse? = deviceInstances.remove(deviceId)

    fun contains(deviceId: String): Boolean = deviceInstances.containsKey(deviceId)

    fun keys(): Set<String> = deviceInstances.keys

    fun values(): Collection<Muse> = deviceInstances.values

    fun clear() { deviceInstances.clear() }

    fun getOrCreate(deviceId: String): Muse? {
        deviceInstances[deviceId]?.let { return it }
        val manager = museManager
        if (manager == null) {
            Log.w(TAG, "MuseManager not set; cannot create device for $deviceId")
            return null
        }
        return try {
            val muse = manager.getMuses().find { it.macAddress == deviceId }
            if (muse != null) {
                deviceInstances[deviceId] = muse
            }
            muse
        } catch (e: Exception) {
            Log.e(TAG, "Error creating device for $deviceId", e)
            null
        }
    }
}


