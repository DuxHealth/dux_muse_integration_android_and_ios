package com.example.muse_app.config

import org.junit.Test
import org.junit.Assert.*

class PresetsConfigTest {
    
    @Test
    fun `getSamplingFrequency extracts frequency from preset description`() {
        // Test various preset descriptions
        assertEquals(64.0, PresetsConfig.getSamplingFrequency("PRESET_50"))
        assertEquals(256.0, PresetsConfig.getSamplingFrequency("PRESET_51"))
        assertEquals(500.0, PresetsConfig.getSamplingFrequency("PRESET_52"))
        assertEquals(1000.0, PresetsConfig.getSamplingFrequency("PRESET_53"))
        assertEquals(64.0, PresetsConfig.getSamplingFrequency("PRESET_1025"))
        assertEquals(256.0, PresetsConfig.getSamplingFrequency("PRESET_1026"))
    }

    @Test
    fun `getSamplingFrequency returns null for invalid preset`() {
        assertNull(PresetsConfig.getSamplingFrequency("INVALID_PRESET"))
        assertNull(PresetsConfig.getSamplingFrequency(null))
    }

    @Test
    fun `getSamplingFrequency handles presets with additional components`() {
        // Test presets with accelerometer, gyroscope, etc.
        assertEquals(64.0, PresetsConfig.getSamplingFrequency("PRESET_55")) // + Accelerometer
        assertEquals(64.0, PresetsConfig.getSamplingFrequency("PRESET_60")) // + Gyroscope
        assertEquals(64.0, PresetsConfig.getSamplingFrequency("PRESET_61")) // + Accelerometer + Gyroscope
    }
}
