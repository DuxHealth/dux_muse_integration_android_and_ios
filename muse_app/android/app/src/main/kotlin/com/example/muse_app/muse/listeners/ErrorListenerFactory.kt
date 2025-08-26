package com.example.muse_app.muse.listeners

import com.choosemuse.libmuse.Muse
import com.choosemuse.libmuse.MuseErrorListener

typealias ErrorHandler = (deviceId: String, code: String, info: String?) -> Unit

object ErrorListenerFactory {
    fun create(deviceId: String, onError: ErrorHandler): MuseErrorListener {
        return object : MuseErrorListener() {
            override fun receiveError(error: com.choosemuse.libmuse.Error, muse: Muse) {
                // libmuse exposes getInfo(); no safe name property guaranteed
                onError(deviceId, "DEVICE_ERROR", error.getInfo())
            }
        }
    }
}


