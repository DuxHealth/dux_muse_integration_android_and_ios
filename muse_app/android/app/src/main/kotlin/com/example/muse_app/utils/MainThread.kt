package com.example.muse_app.utils

import android.os.Handler
import android.os.Looper

object MainThread {
    private val handler = Handler(Looper.getMainLooper())
    fun post(block: () -> Unit) {
        if (Looper.myLooper() == Looper.getMainLooper()) {
            block()
        } else {
            handler.post(block)
        }
    }
}


