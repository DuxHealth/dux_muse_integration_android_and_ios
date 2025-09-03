package com.example.muse_app.permissions

import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import com.example.muse_app.config.Constants

/**
 * Interface for checking permission status.
 * Provides abstraction for permission checking to enable testing and different implementations.
 */
interface PermissionChecker {
    /**
     * Checks if a specific permission is granted.
     * 
     * @param permission The permission to check
     * @return true if the permission is granted, false otherwise
     */
    fun isGranted(permission: String): Boolean
}

/**
 * Android implementation of PermissionChecker using ContextCompat.
 * 
 * @param context The Android context for permission checking
 */
class AndroidPermissionChecker(private val context: Context) : PermissionChecker {
    /**
     * Checks if a specific permission is granted using Android's permission system.
     * 
     * @param permission The permission to check
     * @return true if the permission is granted, false otherwise
     */
    override fun isGranted(permission: String): Boolean {
        return ContextCompat.checkSelfPermission(context, permission) == PackageManager.PERMISSION_GRANTED
    }
}

/**
 * Data class representing the result of a permission request.
 * 
 * @property allGranted Whether all requested permissions were granted
 * @property permissions Map of permission names to their grant status
 */
data class PermissionReport(
    val allGranted: Boolean,
    val permissions: Map<String, Boolean>
)

/**
 * Manager class for handling runtime permissions in the Muse app.
 * Provides methods for checking, requesting, and handling permission results.
 * 
 * @param required Array of required permission strings
 * @param requestCode The request code for permission requests
 * @param checker The permission checker implementation
 */
class PermissionManager(
    private val required: Array<String>,
    private val requestCode: Int,
    private val checker: PermissionChecker
) {

    companion object {
        /**
         * Creates a PermissionManager instance for the given context.
         * Uses default required permissions and request code from Constants.
         * 
         * @param context The Android context
         * @return A configured PermissionManager instance
         */
        fun forContext(context: Context): PermissionManager {
            return PermissionManager(
                required = Constants.Permissions.REQUIRED,
                requestCode = Constants.Permissions.REQUEST_CODE,
                checker = AndroidPermissionChecker(context)
            )
        }
    }

    /**
     * Checks if all required permissions are granted.
     * 
     * @return true if all required permissions are granted, false otherwise
     */
    fun hasRequiredPermissions(): Boolean {
        return required.all { checker.isGranted(it) }
    }

    /**
     * Gets the status of all required permissions.
     * 
     * @return Map of permission names to their grant status
     */
    fun permissionsStatus(): Map<String, Boolean> {
        return required.associateWith { checker.isGranted(it) }
    }

    /**
     * Gets the list of missing permissions.
     * 
     * @return Array of permission strings that are not granted
     */
    fun missingPermissions(): Array<String> {
        return required.filter { !checker.isGranted(it) }.toTypedArray()
    }

    /**
     * Requests all missing required permissions from the user.
     * 
     * @param activity The activity to use for the permission request
     */
    fun requestRequiredPermissions(activity: Activity) {
        val toRequest = missingPermissions()
        if (toRequest.isNotEmpty()) {
            ActivityCompat.requestPermissions(activity, toRequest, requestCode)
        }
    }

    /**
     * Handles the result of a permission request.
     * 
     * @param requestCode The request code that was used for the permission request
     * @param permissions The permissions that were requested
     * @param grantResults The grant results for the corresponding permissions
     * @return PermissionReport if the request code matches, null otherwise
     */
    fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ): PermissionReport? {
        if (requestCode != this.requestCode) return null
        val map = permissions.zip(grantResults.toTypedArray()).associate { (perm, res) ->
            perm to (res == PackageManager.PERMISSION_GRANTED)
        }
        val allGranted = map.values.all { it }
        return PermissionReport(allGranted = allGranted, permissions = map)
    }
}
