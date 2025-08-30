package com.example.muse_app.muse.listeners

import com.choosemuse.libmuse.Muse
import com.choosemuse.libmuse.MuseDataPacket
import com.choosemuse.libmuse.MuseDataPacketType
import com.choosemuse.libmuse.MuseArtifactPacket
import com.choosemuse.libmuse.Eeg
import com.choosemuse.libmuse.Ppg
import org.junit.Before
import org.junit.Test
import org.junit.Assert.*
import org.mockito.Mock
import org.mockito.MockitoAnnotations
import org.mockito.Mockito.*

class DataListenerFactoryTest {
    
    @Mock private lateinit var mockMuse: Muse
    @Mock private lateinit var mockDataPacket: MuseDataPacket
    @Mock private lateinit var mockArtifactPacket: MuseArtifactPacket
    
    private lateinit var dataHandler: DataHandler
    private var capturedDeviceId: String? = null
    private var capturedType: MuseDataPacketType? = null
    private var capturedPayload: Map<String, Any>? = null
    
    @Before
    fun setUp() {
        MockitoAnnotations.openMocks(this)
        
        // Setup data handler to capture calls
        dataHandler = { deviceId, type, payload ->
            capturedDeviceId = deviceId
            capturedType = type
            capturedPayload = payload
        }
        
        // Reset captured values
        capturedDeviceId = null
        capturedType = null
        capturedPayload = null
    }
    
    @Test
    fun testEegQualityPayload() {
        // Given
        val deviceId = "test_device"
        val type = MuseDataPacketType.IS_GOOD
        val listener = DataListenerFactory.create(deviceId, type, dataHandler)
        
        // Mock EEG quality values
        `when`(mockDataPacket.getEegChannelValue(Eeg.EEG1)).thenReturn(0.8) // Good
        `when`(mockDataPacket.getEegChannelValue(Eeg.EEG2)).thenReturn(0.3) // Bad
        `when`(mockDataPacket.getEegChannelValue(Eeg.EEG3)).thenReturn(0.9) // Good
        `when`(mockDataPacket.getEegChannelValue(Eeg.EEG4)).thenReturn(0.1) // Bad
        `when`(mockDataPacket.timestamp()).thenReturn(123456789L)
        
        // When
        listener.receiveMuseDataPacket(mockDataPacket, mockMuse)
        
        // Then
        assertEquals(deviceId, capturedDeviceId)
        assertEquals(type, capturedType)
        assertNotNull(capturedPayload)
        
        val channels = capturedPayload!!["channels"] as? Map<String, Boolean>
        assertNotNull(channels)
        assertEquals(true, channels!!["EEG1"])  // 0.8 > 0.5
        assertEquals(false, channels["EEG2"])  // 0.3 < 0.5
        assertEquals(true, channels["EEG3"])   // 0.9 > 0.5
        assertEquals(false, channels["EEG4"])  // 0.1 < 0.5
        assertEquals(123456789L, capturedPayload!!["timestamp"])
    }
    
    @Test
    fun testPpgQualityPayload() {
        // Given
        val deviceId = "test_device"
        val type = MuseDataPacketType.IS_PPG_GOOD
        val listener = DataListenerFactory.create(deviceId, type, dataHandler)
        
        // Mock PPG quality values
        `when`(mockDataPacket.getPpgChannelValue(Ppg.IR)).thenReturn(0.7)      // Good
        `when`(mockDataPacket.getPpgChannelValue(Ppg.RED)).thenReturn(0.2)     // Bad
        `when`(mockDataPacket.getPpgChannelValue(Ppg.AMBIENT)).thenReturn(0.8) // Good
        `when`(mockDataPacket.timestamp()).thenReturn(123456789L)
        
        // When
        listener.receiveMuseDataPacket(mockDataPacket, mockMuse)
        
        // Then
        assertEquals(deviceId, capturedDeviceId)
        assertEquals(type, capturedType)
        assertNotNull(capturedPayload)
        
        val channels = capturedPayload!!["channels"] as? Map<String, Boolean>
        assertNotNull(channels)
        assertEquals(true, channels!!["IR"])      // 0.7 > 0.5
        assertEquals(false, channels["RED"])     // 0.2 < 0.5
        assertEquals(true, channels["AMBIENT"])  // 0.8 > 0.5
        assertEquals(123456789L, capturedPayload!!["timestamp"])
    }
    
    @Test
    fun testHeartQualityPayload() {
        // Given
        val deviceId = "test_device"
        val type = MuseDataPacketType.IS_HEART_GOOD
        val listener = DataListenerFactory.create(deviceId, type, dataHandler)
        
        // Mock heart quality value
        `when`(mockDataPacket.getPpgChannelValue(Ppg.IR)).thenReturn(0.6) // Good
        `when`(mockDataPacket.timestamp()).thenReturn(123456789L)
        
        // When
        listener.receiveMuseDataPacket(mockDataPacket, mockMuse)
        
        // Then
        assertEquals(deviceId, capturedDeviceId)
        assertEquals(type, capturedType)
        assertNotNull(capturedPayload)
        
        assertEquals(true, capturedPayload!!["isHeartSignalGood"]) // 0.6 > 0.5
        assertEquals(123456789L, capturedPayload!!["timestamp"])
    }
    
    @Test
    fun testArtifactPayload() {
        // Given
        val deviceId = "test_device"
        val type = MuseDataPacketType.ARTIFACTS
        val listener = DataListenerFactory.create(deviceId, type, dataHandler)
        
        // Mock artifact values
        `when`(mockArtifactPacket.headbandOn).thenReturn(true)
        `when`(mockArtifactPacket.blink).thenReturn(false)
        `when`(mockArtifactPacket.jawClench).thenReturn(true)
        `when`(mockArtifactPacket.timestamp).thenReturn(123456789L)
        
        // When
        listener.receiveMuseArtifactPacket(mockArtifactPacket, mockMuse)
        
        // Then
        assertEquals(deviceId, capturedDeviceId)
        assertEquals(type, capturedType)
        assertNotNull(capturedPayload)
        
        assertEquals(true, capturedPayload!!["headbandOn"])
        assertEquals(false, capturedPayload!!["blink"])
        assertEquals(true, capturedPayload!!["jawClench"])
        assertEquals(123456789L, capturedPayload!!["timestamp"])
    }
    
    @Test
    fun testArtifactPacketNotEmittedForNonArtifactType() {
        // Given
        val deviceId = "test_device"
        val type = MuseDataPacketType.EEG // Not ARTIFACTS
        val listener = DataListenerFactory.create(deviceId, type, dataHandler)
        
        // Mock artifact values
        `when`(mockArtifactPacket.headbandOn).thenReturn(true)
        `when`(mockArtifactPacket.blink).thenReturn(false)
        `when`(mockArtifactPacket.jawClench).thenReturn(true)
        `when`(mockArtifactPacket.timestamp).thenReturn(123456789L)
        
        // When
        listener.receiveMuseArtifactPacket(mockArtifactPacket, mockMuse)
        
        // Then
        // No data should be captured since type != ARTIFACTS
        assertNull(capturedDeviceId)
        assertNull(capturedType)
        assertNull(capturedPayload)
    }
}
