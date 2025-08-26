package com.example.muse_app.permissions

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

private class FakePermissionChecker(
    private val granted: Set<String>
) : PermissionChecker {
    override fun isGranted(permission: String): Boolean = granted.contains(permission)
}

class PermissionManagerTest {

    private val required = arrayOf(
        "perm.A",
        "perm.B",
        "perm.C"
    )
    private val requestCode = 42

    @Test
    fun test_hasRequiredPermissions_allGranted_returnsTrue() {
        val checker = FakePermissionChecker(setOf("perm.A", "perm.B", "perm.C"))
        val pm = PermissionManager(required, requestCode, checker)

        assertTrue(pm.hasRequiredPermissions())
        assertEquals(
            mapOf("perm.A" to true, "perm.B" to true, "perm.C" to true),
            pm.permissionsStatus()
        )
        assertTrue(pm.missingPermissions().isEmpty())
    }

    @Test
    fun test_missingPermissions_returnsOnlyMissing() {
        val checker = FakePermissionChecker(setOf("perm.A"))
        val pm = PermissionManager(required, requestCode, checker)

        assertFalse(pm.hasRequiredPermissions())
        val missing = pm.missingPermissions().toSet()
        assertEquals(setOf("perm.B", "perm.C"), missing)
    }

    @Test
    fun test_onRequestPermissionsResult_buildsReport_correctly() {
        val checker = FakePermissionChecker(emptySet())
        val pm = PermissionManager(required, requestCode, checker)

        val perms = arrayOf("perm.A", "perm.B", "perm.C")
        val results = intArrayOf(
            0, // PackageManager.PERMISSION_GRANTED
            -1, // PackageManager.PERMISSION_DENIED
            0  // PackageManager.PERMISSION_GRANTED
        )

        val report = pm.onRequestPermissionsResult(requestCode, perms, results)
        requireNotNull(report)
        assertFalse(report.allGranted)
        assertEquals(
            mapOf(
                "perm.A" to true,
                "perm.B" to false,
                "perm.C" to true
            ),
            report.permissions
        )
    }

    @Test
    fun test_onRequestPermissionsResult_wrongRequestCode_returnsNull() {
        val checker = FakePermissionChecker(emptySet())
        val pm = PermissionManager(required, requestCode, checker)

        val report = pm.onRequestPermissionsResult(999, arrayOf("perm.A"), intArrayOf(0))
        assertNull(report)
    }
}

