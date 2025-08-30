package com.example.muse_app

import com.example.muse_app.config.Constants
import org.junit.Test
import org.junit.Assert.*

class ConstantsTest {
    
    @Test
    fun testQualityMethodConstantsExist() {
        // Verify quality method constants are defined
        assertNotNull("START_EEG_QUALITY should be defined", Constants.Methods.START_EEG_QUALITY)
        assertNotNull("STOP_EEG_QUALITY should be defined", Constants.Methods.STOP_EEG_QUALITY)
        assertNotNull("START_PPG_QUALITY should be defined", Constants.Methods.START_PPG_QUALITY)
        assertNotNull("STOP_PPG_QUALITY should be defined", Constants.Methods.STOP_PPG_QUALITY)
        assertNotNull("START_FNIR_QUALITY should be defined", Constants.Methods.START_FNIR_QUALITY)
        assertNotNull("STOP_FNIR_QUALITY should be defined", Constants.Methods.STOP_FNIR_QUALITY)
        assertNotNull("START_ARTIFACTS should be defined", Constants.Methods.START_ARTIFACTS)
        assertNotNull("STOP_ARTIFACTS should be defined", Constants.Methods.STOP_ARTIFACTS)
    }
    
    @Test
    fun testQualityMethodConstantsValues() {
        // Verify quality method constants have correct string values
        assertEquals("startEegQuality", Constants.Methods.START_EEG_QUALITY)
        assertEquals("stopEegQuality", Constants.Methods.STOP_EEG_QUALITY)
        assertEquals("startPpgQuality", Constants.Methods.START_PPG_QUALITY)
        assertEquals("stopPpgQuality", Constants.Methods.STOP_PPG_QUALITY)
        assertEquals("startFnirQuality", Constants.Methods.START_FNIR_QUALITY)
        assertEquals("stopFnirQuality", Constants.Methods.STOP_FNIR_QUALITY)
        assertEquals("startArtifacts", Constants.Methods.START_ARTIFACTS)
        assertEquals("stopArtifacts", Constants.Methods.STOP_ARTIFACTS)
    }
    
    @Test
    fun testQualityErrorCodesExist() {
        // Verify quality error codes are defined
        assertNotNull("QUALITY_START_ERROR should be defined", Constants.ErrorCodes.QUALITY_START_ERROR)
        assertNotNull("QUALITY_STOP_ERROR should be defined", Constants.ErrorCodes.QUALITY_STOP_ERROR)
    }
    
    @Test
    fun testQualityErrorCodesValues() {
        // Verify quality error codes have correct string values
        assertEquals("QUALITY_START_ERROR", Constants.ErrorCodes.QUALITY_START_ERROR)
        assertEquals("QUALITY_STOP_ERROR", Constants.ErrorCodes.QUALITY_STOP_ERROR)
    }
    
    @Test
    fun testDataPacketEventTypeExists() {
        // Verify DATA_PACKET event type exists for quality data streaming
        assertNotNull("DATA_PACKET should be defined", Constants.EventTypes.DATA_PACKET)
        assertEquals("dataPacket", Constants.EventTypes.DATA_PACKET)
    }
}
