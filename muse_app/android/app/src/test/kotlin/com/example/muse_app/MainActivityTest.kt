package com.example.muse_app

import android.Manifest
import org.junit.Test
import org.junit.Assert.*
import kotlin.reflect.full.companionObject
import kotlin.reflect.full.declaredMemberProperties
import kotlin.reflect.jvm.isAccessible

/**
 * Unit tests for MainActivity
 */
class MainActivityTest {

    @Test
    fun `test constant values are correctly defined`() {
        // Use reflection to access companion object constants
        val companion = MainActivity::class.companionObject
        assertNotNull("MainActivity should have a companion object", companion)
        
        val companionInstance = companion!!.objectInstance
        assertNotNull("Companion object should have an instance", companionInstance)
        
        // Test METHOD_CHANNEL_NAME
        val methodChannelName = getPrivateConstant(companion, companionInstance, "METHOD_CHANNEL_NAME")
        assertEquals("Method channel name should match expected value", "muse_methods", methodChannelName)
        
        // Test EVENT_CHANNEL_NAME  
        val eventChannelName = getPrivateConstant(companion, companionInstance, "EVENT_CHANNEL_NAME")
        assertEquals("Event channel name should match expected value", "muse_events", eventChannelName)
        
        // Test PERMISSION_REQUEST_CODE
        val permissionRequestCode = getPrivateConstant(companion, companionInstance, "PERMISSION_REQUEST_CODE")
        assertEquals("Permission request code should match expected value", 1001, permissionRequestCode)
    }
    
    @Test
    fun `test required permissions array contains expected permissions`() {
        val companion = MainActivity::class.companionObject!!
        val companionInstance = companion.objectInstance!!
        
        @Suppress("UNCHECKED_CAST")
        val requiredPermissions = getPrivateConstant(companion, companionInstance, "REQUIRED_PERMISSIONS") as Array<String>
        
        assertEquals("Should have exactly 3 required permissions", 3, requiredPermissions.size)
        assertTrue("Should contain BLUETOOTH_SCAN", requiredPermissions.contains(Manifest.permission.BLUETOOTH_SCAN))
        assertTrue("Should contain BLUETOOTH_CONNECT", requiredPermissions.contains(Manifest.permission.BLUETOOTH_CONNECT))
        assertTrue("Should contain ACCESS_FINE_LOCATION", requiredPermissions.contains(Manifest.permission.ACCESS_FINE_LOCATION))
    }
    
    @Test
    fun `test channel names match Flutter platform channel expectations`() {
        val companion = MainActivity::class.companionObject!!
        val companionInstance = companion.objectInstance!!
        
        // Test that our channel names match the expected Flutter platform channel names
        val methodChannelName = getPrivateConstant(companion, companionInstance, "METHOD_CHANNEL_NAME")
        val eventChannelName = getPrivateConstant(companion, companionInstance, "EVENT_CHANNEL_NAME")
        
        // These should match what's defined in Flutter lib/services/muse_platform_channel.dart
        assertEquals("Method channel name should match Flutter expectations", "muse_methods", methodChannelName)
        assertEquals("Event channel name should match Flutter expectations", "muse_events", eventChannelName)
        
        // Channel names should be different
        assertNotEquals("Method and Event channel names should be different", methodChannelName, eventChannelName)
        
        // Channel names should not be empty or null
        assertNotNull("Method channel name should not be null", methodChannelName)
        assertNotNull("Event channel name should not be null", eventChannelName)
        assertTrue("Method channel name should not be empty", (methodChannelName as String).isNotEmpty())
        assertTrue("Event channel name should not be empty", (eventChannelName as String).isNotEmpty())
    }
    
    private fun getPrivateConstant(companion: kotlin.reflect.KClass<*>, instance: Any?, propertyName: String): Any? {
        val property = companion.declaredMemberProperties.find { it.name == propertyName }
        assertNotNull("Property $propertyName should exist", property)
        
        property!!.isAccessible = true
        return property.call(instance)
    }
}
