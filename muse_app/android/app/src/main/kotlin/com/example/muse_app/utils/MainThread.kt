package com.example.muse_app.utils

import android.os.Handler
import android.os.Looper

/**
 * Utility object for posting operations to the main thread.
 * Provides a safe way to execute code on the main thread from background threads.
 */
object MainThread {
    private val handler = Handler(Looper.getMainLooper())
    
    /**
     * Posts a block of code to be executed on the main thread.
     * If already on the main thread, executes immediately; otherwise posts to the main thread handler.
     * 
     * @param block The code block to execute on the main thread
     */
    fun post(block: () -> Unit) {
        if (Looper.myLooper() == Looper.getMainLooper()) {
            block()
        } else {
            handler.post(block)
        }
    }
}


