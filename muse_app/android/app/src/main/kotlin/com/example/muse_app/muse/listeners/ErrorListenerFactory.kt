package com.example.muse_app.muse.listeners

import com.choosemuse.libmuse.Muse
import com.choosemuse.libmuse.MuseErrorListener

/**
 * Type alias for error handlers.
 * 
 * @param deviceId The ID of the device that encountered an error
 * @param code The error code
 * @param info Additional error information
 */
typealias ErrorHandler = (deviceId: String, code: String, info: String?) -> Unit

/**
 * Factory object for creating MuseErrorListener instances.
 * Provides a convenient way to create error listeners with custom error handlers.
 */
object ErrorListenerFactory {
    /**
     * Creates a MuseErrorListener with a custom error handler.
     * 
     * @param deviceId The device ID to associate with this listener
     * @param onError The handler to call when an error occurs
     * @return A configured MuseErrorListener instance
     */
    fun create(deviceId: String, onError: ErrorHandler): MuseErrorListener {
        return object : MuseErrorListener() {
            override fun receiveError(error: com.choosemuse.libmuse.Error, muse: Muse) {
                // libmuse exposes getInfo(); no safe name property guaranteed
                onError(deviceId, "DEVICE_ERROR", error.getInfo())
            }
        }
    }
}


