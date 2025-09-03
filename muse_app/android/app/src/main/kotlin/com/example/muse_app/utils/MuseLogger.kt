package com.example.muse_app.utils

import android.util.Log
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone

/**
 * Centralized logging utility for the Muse Android app
 * Provides structured logging with consistent formatting and conditional logging
 */
object DuxMuseLogger {
    private const val DEFAULT_TAG = "MuseApp"
    
    /**
     * Log levels corresponding to Android Log levels.
     * 
     * @property value The corresponding Android Log level value
     */
    enum class Level(val value: Int) {
        /** Verbose log level */
        VERBOSE(Log.VERBOSE),
        /** Debug log level */
        DEBUG(Log.DEBUG),
        /** Info log level */
        INFO(Log.INFO),
        /** Warning log level */
        WARN(Log.WARN),
        /** Error log level */
        ERROR(Log.ERROR)
    }
    
    // Current log level (configurable for production)
    var currentLevel: Level = Level.DEBUG
    
    /**
     * Adds timestamp to log message.
     * 
     * @param message The log message
     * @return The message with ISO timestamp prefix
     */
    private fun withTs(message: String): String {
        val formatter = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", Locale.US)
        formatter.timeZone = TimeZone.getTimeZone("UTC")
        val isoTimestamp = formatter.format(Date())
        return "[" + isoTimestamp + "] " + message
    }

    /**
     * Logs a verbose message.
     * 
     * @param message The message to log
     * @param tag The log tag (defaults to DEFAULT_TAG)
     * @param throwable Optional throwable to log
     */
    fun v(message: String, tag: String = DEFAULT_TAG, throwable: Throwable? = null) {
        if (shouldLog(Level.VERBOSE)) {
            if (throwable != null) {
                Log.v(tag, withTs(message), throwable)
            } else {
                Log.v(tag, withTs(message))
            }
        }
    }
    
    /**
     * Logs a debug message.
     * 
     * @param message The message to log
     * @param tag The log tag (defaults to DEFAULT_TAG)
     * @param throwable Optional throwable to log
     */
    fun d(message: String, tag: String = DEFAULT_TAG, throwable: Throwable? = null) {
        if (shouldLog(Level.DEBUG)) {
            if (throwable != null) {
                Log.d(tag, withTs(message), throwable)
            } else {
                Log.d(tag, withTs(message))
            }
        }
    }
    
    /**
     * Logs an info message.
     * 
     * @param message The message to log
     * @param tag The log tag (defaults to DEFAULT_TAG)
     * @param throwable Optional throwable to log
     */
    fun i(message: String, tag: String = DEFAULT_TAG, throwable: Throwable? = null) {
        if (shouldLog(Level.INFO)) {
            if (throwable != null) {
                Log.i(tag, withTs(message), throwable)
            } else {
                Log.i(tag, withTs(message))
            }
        }
    }
    
    /**
     * Logs a warning message.
     * 
     * @param message The message to log
     * @param tag The log tag (defaults to DEFAULT_TAG)
     * @param throwable Optional throwable to log
     */
    fun w(message: String, tag: String = DEFAULT_TAG, throwable: Throwable? = null) {
        if (shouldLog(Level.WARN)) {
            if (throwable != null) {
                Log.w(tag, withTs(message), throwable)
            } else {
                Log.w(tag, withTs(message))
            }
        }
    }
    
    /**
     * Logs an error message.
     * 
     * @param message The message to log
     * @param tag The log tag (defaults to DEFAULT_TAG)
     * @param throwable Optional throwable to log
     */
    fun e(message: String, tag: String = DEFAULT_TAG, throwable: Throwable? = null) {
        if (shouldLog(Level.ERROR)) {
            if (throwable != null) {
                Log.e(tag, withTs(message), throwable)
            } else {
                Log.e(tag, withTs(message))
            }
        }
    }
    
    /**
     * Logs platform channel method calls.
     * 
     * @param method The method name that was called
     * @param parameters Optional parameters map
     */
    fun platformCall(method: String, parameters: Map<String, Any?>? = null) {
        val paramStr = parameters?.let { " with $it" } ?: ""
        i("Platform Call: $method$paramStr", "PlatformChannel")
    }
    
    /**
     * Logs platform channel responses.
     * 
     * @param method The method name that was called
     * @param result The result of the method call
     * @param success Whether the call was successful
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
     * Logs Muse SDK events.
     * 
     * @param event The event name
     * @param details Optional event details
     */
    fun museEvent(event: String, details: String? = null) {
        val message = "Muse Event: $event${details?.let { " - $it" } ?: ""}"
        i(message, "MuseSDK")
    }
    
    /**
     * Logs permission events.
     * 
     * @param message The permission message
     * @param granted Optional grant status
     */
    fun permission(message: String, granted: Boolean? = null) {
        val status = granted?.let { if (it) " [GRANTED]" else " [DENIED]" } ?: ""
        i("Permission: $message$status", "Permissions")
    }
    
    /**
     * Checks if we should log at the specified level.
     * 
     * @param level The log level to check
     * @return true if we should log at this level, false otherwise
     */
    private fun shouldLog(level: Level): Boolean {
        return level.value >= currentLevel.value
    }
}
