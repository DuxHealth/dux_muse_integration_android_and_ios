package com.example.muse_app.muse

import android.util.Log
import com.choosemuse.libmuse.Muse
import com.choosemuse.libmuse.MuseManagerAndroid

/**
 * Registry class for managing Muse device instances.
 * Provides a centralized way to store, retrieve, and manage Muse device objects.
 */
class DeviceRegistry {

    companion object { private const val TAG = "DeviceRegistry" }

    private val deviceInstances = mutableMapOf<String, Muse>()
    private var museManager: MuseManagerAndroid? = null

    /**
     * Sets the MuseManager instance for device creation operations.
     * 
     * @param manager The MuseManagerAndroid instance to use
     */
    fun setMuseManager(manager: MuseManagerAndroid) {
        museManager = manager
    }

    /**
     * Gets a Muse device instance by its ID.
     * 
     * @param deviceId The device ID to retrieve
     * @return The Muse device instance or null if not found
     */
    fun get(deviceId: String): Muse? = deviceInstances[deviceId]

    /**
     * Stores a Muse device instance in the registry.
     * 
     * @param deviceId The device ID to associate with the device
     * @param muse The Muse device instance to store
     */
    fun put(deviceId: String, muse: Muse) {
        deviceInstances[deviceId] = muse
    }

    /**
     * Removes a Muse device instance from the registry.
     * 
     * @param deviceId The device ID to remove
     * @return The removed Muse device instance or null if not found
     */
    fun remove(deviceId: String): Muse? = deviceInstances.remove(deviceId)

    /**
     * Checks if a device ID exists in the registry.
     * 
     * @param deviceId The device ID to check
     * @return true if the device ID exists, false otherwise
     */
    fun contains(deviceId: String): Boolean = deviceInstances.containsKey(deviceId)

    /**
     * Gets all device IDs in the registry.
     * 
     * @return Set of all device IDs
     */
    fun keys(): Set<String> = deviceInstances.keys

    /**
     * Gets all Muse device instances in the registry.
     * 
     * @return Collection of all Muse device instances
     */
    fun values(): Collection<Muse> = deviceInstances.values

    /**
     * Clears all device instances from the registry.
     */
    fun clear() { deviceInstances.clear() }

    /**
     * Gets an existing Muse device instance or creates a new one if it doesn't exist.
     * Searches the MuseManager for the device and adds it to the registry if found.
     * 
     * @param deviceId The device ID to get or create
     * @return The Muse device instance or null if not found/created
     */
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


