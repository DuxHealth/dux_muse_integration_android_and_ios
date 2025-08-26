package com.example.muse_app.permissions

import android.app.Activity
import android.content.Context
import android.content.pm.PackageManager
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import com.example.muse_app.config.Constants

interface PermissionChecker {
    fun isGranted(permission: String): Boolean
}

class AndroidPermissionChecker(private val context: Context) : PermissionChecker {
    override fun isGranted(permission: String): Boolean {
        return ContextCompat.checkSelfPermission(context, permission) == PackageManager.PERMISSION_GRANTED
    }
}

data class PermissionReport(
    val allGranted: Boolean,
    val permissions: Map<String, Boolean>
)

class PermissionManager(
    private val required: Array<String>,
    private val requestCode: Int,
    private val checker: PermissionChecker
) {

    companion object {
        fun forContext(context: Context): PermissionManager {
            return PermissionManager(
                required = Constants.Permissions.REQUIRED,
                requestCode = Constants.Permissions.REQUEST_CODE,
                checker = AndroidPermissionChecker(context)
            )
        }
    }

    fun hasRequiredPermissions(): Boolean {
        return required.all { checker.isGranted(it) }
    }

    fun permissionsStatus(): Map<String, Boolean> {
        return required.associateWith { checker.isGranted(it) }
    }

    fun missingPermissions(): Array<String> {
        return required.filter { !checker.isGranted(it) }.toTypedArray()
    }

    fun requestRequiredPermissions(activity: Activity) {
        val toRequest = missingPermissions()
        if (toRequest.isNotEmpty()) {
            ActivityCompat.requestPermissions(activity, toRequest, requestCode)
        }
    }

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
