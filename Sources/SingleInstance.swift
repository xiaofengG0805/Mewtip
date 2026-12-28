// SPDX-License-Identifier: GPL-3.0-only
// Copyright (C) 2026 xiaofengG0805 and Mewtip contributors

import Foundation
import Darwin
import Dispatch

/// One owner per user, independent of which copy or shortcut was opened.
/// The lock is attached to the open descriptor. Never delete the lock file:
/// two processes locking different inodes could both think they are first.
final class SingleInstance {
    private let file:FileHandle
    private var ticket:UInt64
    private var source:DispatchSourceFileSystemObject?

    private init(_ file:FileHandle, baseline:UInt64) {
        self.file=file
        ticket=baseline
    }

    static func acquire() throws -> SingleInstance? {
        let support=try FileManager.default.url(for:.applicationSupportDirectory, in:.userDomainMask,
                                                appropriateFor:nil,create:true)
        let id=Bundle.main.bundleIdentifier ?? "local.pointercat.desktop"
        return try acquire(in:support.appendingPathComponent(id,isDirectory:true))
    }

    /// nil means a running copy received the reopen request.
    static func acquire(in directory:URL) throws -> SingleInstance? {
        try FileManager.default.createDirectory(at:directory,withIntermediateDirectories:true,
                                                attributes:[.posixPermissions:0o700])
        let url=directory.appendingPathComponent("instance.lock")
        let fd=Darwin.open(url.path,O_RDWR | O_CREAT | O_NOFOLLOW | O_CLOEXEC,0o600)
        guard fd>=0 else {throw posixError()}
        let file=FileHandle(fileDescriptor:fd,closeOnDealloc:true)
        var info=stat()
        guard fstat(fd,&info)==0 else {throw posixError()}
        guard info.st_uid==geteuid(),info.st_nlink==1,(info.st_mode & S_IFMT)==S_IFREG else {
            throw POSIXError(.EACCES)
        }

        // Read before election. A second copy can arrive after we take the
        // lock but before AppKit has attached the file event source.
        let baseline=try readTicket(fd)
        if flock(fd,LOCK_EX | LOCK_NB)==0 {
            return SingleInstance(file,baseline:baseline)
        }
        guard errno==EWOULDBLOCK else {throw posixError()}

        // A fixed-size token coalesces bursts without sending any user data.
        // Nobody waits for or polls the main process.
        var request=UInt64.random(in:1...UInt64.max)
        let count=MemoryLayout<UInt64>.size
        guard pwrite(fd,&request,count,0)==count else {throw posixError()}
        // Take over if the old process exited during the handoff.
        if flock(fd,LOCK_EX | LOCK_NB)==0 {
            return SingleInstance(file,baseline:request)
        }
        guard errno==EWOULDBLOCK else {throw posixError()}
        try file.close()
        return nil
    }

    private static func posixError()->POSIXError {
        POSIXError(POSIXErrorCode(rawValue:errno) ?? .EIO)
    }
    private static func readTicket(_ fd:Int32) throws -> UInt64 {
        var value:UInt64=0
        let n=pread(fd,&value,MemoryLayout<UInt64>.size,0)
        guard n>=0 else {throw posixError()}
        return value
    }

    func listen(_ reopen:@escaping ()->Void) {
        precondition(source==nil)
        let watcher=DispatchSource.makeFileSystemObjectSource(fileDescriptor:file.fileDescriptor,
                                                              eventMask:.write,queue:.main)
        let check:()->Void={ [weak self] in
            guard let self else {return}
            do {
                let latest=try Self.readTicket(self.file.fileDescriptor)
                guard latest != self.ticket else {return}
                self.ticket=latest
                reopen()
            } catch {
                NSLog("Mewtip could not read a reopen request: %@",error.localizedDescription)
            }
        }
        // A request during startup is delivered only after the correct
        // window (including the first-adoption sheet) is ready.
        watcher.setRegistrationHandler(handler:check)
        watcher.setEventHandler(handler:check)
        watcher.setCancelHandler { [file] in try? file.close() }
        source=watcher
        watcher.activate()
    }
    deinit {source?.cancel()}
}
