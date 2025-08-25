package com.example.muse_app.utils

import android.util.Log

/**
 * Centralized logging utility for the Muse Android app
 * Provides structured logging with consistent formatting and conditional logging
 */
object MuseLogger {
    private const val DEFAULT_TAG = "MuseApp"
    
    // Log levels
    enum class Level(val value: Int) {
        VERBOSE(Log.VERBOSE),
        DEBUG(Log.DEBUG),
        INFO(Log.INFO),
        WARN(Log.WARN),
        ERROR(Log.ERROR)
    }
    
    // Current log level (configurable for production)
    var currentLevel: Level = Level.DEBUG
    
    /**
     * Log verbose message
     */
    fun v(message: String, tag: String = DEFAULT_TAG, throwable: Throwable? = null) {
        if (shouldLog(Level.VERBOSE)) {
            if (throwable != null) {
                Log.v(tag, message, throwable)
            } else {
                Log.v(tag, message)
            }
        }
    }
    
    /**
     * Log debug message
     */
    fun d(message: String, tag: String = DEFAULT_TAG, throwable: Throwable? = null) {
        if (shouldLog(Level.DEBUG)) {
            if (throwable != null) {
                Log.d(tag, message, throwable)
            } else {
                Log.d(tag, message)
            }
        }
    }
    
    /**
     * Log info message
     */
    fun i(message: String, tag: String = DEFAULT_TAG, throwable: Throwable? = null) {
        if (shouldLog(Level.INFO)) {
            if (throwable != null) {
                Log.i(tag, message, throwable)
            } else {
                Log.i(tag, message)
            }
        }
    }
    
    /**
     * Log warning message
     */
    fun w(message: String, tag: String = DEFAULT_TAG, throwable: Throwable? = null) {
        if (shouldLog(Level.WARN)) {
            if (throwable != null) {
                Log.w(tag, message, throwable)
            } else {
                Log.w(tag, message)
            }
        }
    }
    
    /**
     * Log error message
     */
    fun e(message: String, tag: String = DEFAULT_TAG, throwable: Throwable? = null) {
        if (shouldLog(Level.ERROR)) {
            if (throwable != null) {
                Log.e(tag, message, throwable)
            } else {
                Log.e(tag, message)
            }
        }
    }
    
    /**
     * Log platform channel method calls
     */
    fun platformCall(method: String, parameters: Map<String, Any?>? = null) {
        val paramStr = parameters?.let { " with $it" } ?: ""
        i("Platform Call: $method$paramStr", "PlatformChannel")
    }
    
    /**
     * Log platform channel responses
     */
    fun platformResponse(method: String, result: Any?, success: Boolean = true) {
        val message = "Platform Response: $method -> $result"
        if (success) {
            i(message, "PlatformChannel")
        } else {
            e(message, "PlatformChannel")
        }
    }
    
    /**
     * Log Muse SDK events
     */
    fun museEvent(event: String, details: String? = null) {
        val message = "Muse Event: $event${details?.let { " - $it" } ?: ""}"
        i(message, "MuseSDK")
    }
    
    /**
     * Log permission events
     */
    fun permission(message: String, granted: Boolean? = null) {
        val status = granted?.let { if (it) " [GRANTED]" else " [DENIED]" } ?: ""
        i("Permission: $message$status", "Permissions")
    }
    
    /**
     * Check if we should log at this level
     */
    private fun shouldLog(level: Level): Boolean {
        return level.value >= currentLevel.value
    }
}
