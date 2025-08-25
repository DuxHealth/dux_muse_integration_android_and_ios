package com.example.muse_app

import android.Manifest
import android.content.pm.PackageManager
import androidx.core.content.ContextCompat
import androidx.test.core.app.ApplicationProvider
import androidx.test.ext.junit.runners.AndroidJUnit4
import io.mockk.*
import org.junit.Before
import org.junit.Test
import org.junit.runner.RunWith
import org.robolectric.Robolectric
import org.robolectric.RobolectricTestRunner
import org.robolectric.annotation.Config
import kotlin.test.assertFalse
import kotlin.test.assertTrue

/**
 * Unit tests for permission-related logic in MainActivity
 */
@RunWith(RobolectricTestRunner::class)
@Config(sdk = [33]) // Target Android 13
class PermissionLogicTest {

    private lateinit var mainActivity: MainActivity
    
    @Before
    fun setUp() {
        // Create MainActivity using Robolectric
        val activityController = Robolectric.buildActivity(MainActivity::class.java)
        mainActivity = activityController.create().resume().get()
    }
    
    @Test
    fun `test hasRequiredPermissions returns true when all permissions granted`() {
        // Mock ContextCompat to return PERMISSION_GRANTED for all permissions
        mockkStatic(ContextCompat::class)
        
        every { 
            ContextCompat.checkSelfPermission(any(), Manifest.permission.BLUETOOTH_SCAN) 
        } returns PackageManager.PERMISSION_GRANTED
        
        every { 
            ContextCompat.checkSelfPermission(any(), Manifest.permission.BLUETOOTH_CONNECT) 
        } returns PackageManager.PERMISSION_GRANTED
        
        every { 
            ContextCompat.checkSelfPermission(any(), Manifest.permission.ACCESS_FINE_LOCATION) 
        } returns PackageManager.PERMISSION_GRANTED
        
        // Test the method
        val result = callPrivateMethod(mainActivity, "hasRequiredPermissions") as Boolean
        assertTrue(result, "Should return true when all permissions are granted")
        
        // Verify all permissions were checked
        verify { ContextCompat.checkSelfPermission(any(), Manifest.permission.BLUETOOTH_SCAN) }
        verify { ContextCompat.checkSelfPermission(any(), Manifest.permission.BLUETOOTH_CONNECT) }
        verify { ContextCompat.checkSelfPermission(any(), Manifest.permission.ACCESS_FINE_LOCATION) }
        
        unmockkStatic(ContextCompat::class)
    }
    
    @Test
    fun `test hasRequiredPermissions returns false when BLUETOOTH_SCAN denied`() {
        mockkStatic(ContextCompat::class)
        
        // Mock BLUETOOTH_SCAN as denied, others granted
        every { 
            ContextCompat.checkSelfPermission(any(), Manifest.permission.BLUETOOTH_SCAN) 
        } returns PackageManager.PERMISSION_DENIED
        
        every { 
            ContextCompat.checkSelfPermission(any(), Manifest.permission.BLUETOOTH_CONNECT) 
        } returns PackageManager.PERMISSION_GRANTED
        
        every { 
            ContextCompat.checkSelfPermission(any(), Manifest.permission.ACCESS_FINE_LOCATION) 
        } returns PackageManager.PERMISSION_GRANTED
        
        val result = callPrivateMethod(mainActivity, "hasRequiredPermissions") as Boolean
        assertFalse(result, "Should return false when BLUETOOTH_SCAN is denied")
        
        unmockkStatic(ContextCompat::class)
    }
    
    @Test
    fun `test hasRequiredPermissions returns false when BLUETOOTH_CONNECT denied`() {
        mockkStatic(ContextCompat::class)
        
        every { 
            ContextCompat.checkSelfPermission(any(), Manifest.permission.BLUETOOTH_SCAN) 
        } returns PackageManager.PERMISSION_GRANTED
        
        every { 
            ContextCompat.checkSelfPermission(any(), Manifest.permission.BLUETOOTH_CONNECT) 
        } returns PackageManager.PERMISSION_DENIED
        
        every { 
            ContextCompat.checkSelfPermission(any(), Manifest.permission.ACCESS_FINE_LOCATION) 
        } returns PackageManager.PERMISSION_GRANTED
        
        val result = callPrivateMethod(mainActivity, "hasRequiredPermissions") as Boolean
        assertFalse(result, "Should return false when BLUETOOTH_CONNECT is denied")
        
        unmockkStatic(ContextCompat::class)
    }
    
    @Test
    fun `test hasRequiredPermissions returns false when ACCESS_FINE_LOCATION denied`() {
        mockkStatic(ContextCompat::class)
        
        every { 
            ContextCompat.checkSelfPermission(any(), Manifest.permission.BLUETOOTH_SCAN) 
        } returns PackageManager.PERMISSION_GRANTED
        
        every { 
            ContextCompat.checkSelfPermission(any(), Manifest.permission.BLUETOOTH_CONNECT) 
        } returns PackageManager.PERMISSION_GRANTED
        
        every { 
            ContextCompat.checkSelfPermission(any(), Manifest.permission.ACCESS_FINE_LOCATION) 
        } returns PackageManager.PERMISSION_DENIED
        
        val result = callPrivateMethod(mainActivity, "hasRequiredPermissions") as Boolean
        assertFalse(result, "Should return false when ACCESS_FINE_LOCATION is denied")
        
        unmockkStatic(ContextCompat::class)
    }
    
    @Test
    fun `test hasRequiredPermissions returns false when all permissions denied`() {
        mockkStatic(ContextCompat::class)
        
        // Mock all permissions as denied
        every { 
            ContextCompat.checkSelfPermission(any(), any()) 
        } returns PackageManager.PERMISSION_DENIED
        
        val result = callPrivateMethod(mainActivity, "hasRequiredPermissions") as Boolean
        assertFalse(result, "Should return false when all permissions are denied")
        
        unmockkStatic(ContextCompat::class)
    }
    
    /**
     * Helper method to call private methods using reflection
     */
    private fun callPrivateMethod(instance: Any, methodName: String, vararg args: Any?): Any? {
        val method = instance.javaClass.getDeclaredMethod(methodName, *args.map { it?.javaClass }.toTypedArray())
        method.isAccessible = true
        return method.invoke(instance, *args)
    }
}
