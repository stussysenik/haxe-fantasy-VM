/**
 * Memory64.hx — Simplified memory for the fantasy VM.
 *
 * Flat memory model using Bytes. Addresses are Int (32-bit).
 * For a fantasy VM, 256MB is more than enough.
 */
package engine64;

class Memory64 {
  public var rom:MemorySegment;
  public var vram:MemorySegment;
  public var ram:MemorySegment;

  public function new() {
    rom = new MemorySegment(0x0000, 0x10000);      // 64KB ROM
    vram = new MemorySegment(0x10000, 0xFF0000);    // 16MB VRAM
    ram = new MemorySegment(0x1000000, 0x1000000);  // 256MB RAM
  }

  public function loadROM(data:haxe.io.Bytes):Void {
    rom.loadData(data);
  }

  public function read8(addr:Int):Int return resolve(addr).segment.read8(resolve(addr).offset);
  public function read16(addr:Int):Int return resolve(addr).segment.read16(resolve(addr).offset);
  public function read32(addr:Int):Int return resolve(addr).segment.read32(resolve(addr).offset);

  public function write8(addr:Int, v:Int):Void { var l = resolve(addr); l.segment.write8(l.offset, v); }
  public function write16(addr:Int, v:Int):Void { var l = resolve(addr); l.segment.write16(l.offset, v); }
  public function write32(addr:Int, v:Int):Void { var l = resolve(addr); l.segment.write32(l.offset, v); }

  function resolve(addr:Int):{ segment:MemorySegment, offset:Int } {
    if (addr >= 0 && addr <= 0xFFFF) return { segment: rom, offset: addr };
    if (addr >= 0x10000 && addr <= 0xFFFFFF) return { segment: vram, offset: addr - 0x10000 };
    if (addr >= 0x1000000) return { segment: ram, offset: addr - 0x1000000 };
    throw 'Memory fault: address $addr out of bounds';
  }
}

class MemorySegment {
  public var baseAddress:Int;
  public var size(default, null):Int;
  var data:haxe.io.Bytes;

  public function new(base:Int, size:Int) {
    this.baseAddress = base;
    this.size = size;
    this.data = haxe.io.Bytes.alloc(size);
  }

  public function loadData(bytes:haxe.io.Bytes):Void {
    var len = bytes.length < size ? bytes.length : size;
    for (i in 0...len) data.set(i, bytes.get(i));
  }

  inline function check(offset:Int):Void {
    if (offset < 0 || offset >= size) throw 'Segment: offset $offset out of bounds';
  }

  public function read8(offset:Int):Int { check(offset); return data.get(offset); }
  public function read16(offset:Int):Int { check(offset + 1); return (data.get(offset) << 8) | data.get(offset + 1); }
  public function read32(offset:Int):Int { check(offset + 3); return (data.get(offset) << 24) | (data.get(offset+1) << 16) | (data.get(offset+2) << 8) | data.get(offset+3); }

  public function write8(offset:Int, value:Int):Void { check(offset); data.set(offset, value & 0xFF); }
  public function write16(offset:Int, value:Int):Void { check(offset + 1); data.set(offset, (value >> 8) & 0xFF); data.set(offset+1, value & 0xFF); }
  public function write32(offset:Int, value:Int):Void { check(offset + 3); data.set(offset, (value >> 24) & 0xFF); data.set(offset+1, (value >> 16) & 0xFF); data.set(offset+2, (value >> 8) & 0xFF); data.set(offset+3, value & 0xFF); }

  public function fill(offset:Int, value:Int, count:Int):Void {
    for (i in 0...count) { if (offset + i >= size) break; data.set(offset + i, value & 0xFF); }
  }
}
