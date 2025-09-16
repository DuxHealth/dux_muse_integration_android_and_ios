import Foundation

/**
 * Interface for emitting events to Flutter.
 * Provides a contract for sending events with type and data payload.
 */
public protocol EventEmitter {
    /**
     * Emits an event with the specified type and data.
     * 
     * - Parameters:
     *   - type: The event type identifier
     *   - data: The event data payload
     */
    func emit(type: String, data: [String: Any])
}

/**
 * Extended event emitter interface for sending typed AppEvent objects directly.
 * Provides type-safe event emission with structured AppEvent objects.
 */
public protocol EventEmitterEx: EventEmitter {
    /**
     * Emits a typed AppEvent object directly.
     * 
     * - Parameter event: The AppEvent object to emit
     */
    func emitEvent(event: AppEvent)
}
