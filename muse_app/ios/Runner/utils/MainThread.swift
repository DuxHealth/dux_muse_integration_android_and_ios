import Foundation

/// Utility object for posting operations to the main thread.
/// Provides a safe way to execute code on the main thread from background threads.
public struct MainThread {
    
    /// Posts a block of code to be executed on the main thread.
    /// If already on the main thread, executes immediately; otherwise posts to the main thread handler.
    /// 
    /// - Parameter block: The code block to execute on the main thread
    public static func post(_ block: @escaping () -> Void) {
        if Thread.isMainThread {
            block()
        } else {
            DispatchQueue.main.async {
                block()
            }
        }
    }
}
