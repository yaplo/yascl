

use "lib/bool.yap"

seq Mem 
{
    // null pointer contant.
    // mostly semantic.
    NULL 
}

/// @note: Sets all quads to value.
/// @arg buf: Array to be written into.
/// @arg value: Value to write.
/// @arg count: Amount of quads to write.
/// @tags: mem memory set write setall array memset
fn Mem::Set(buf, value, count)
{
    put i = 0;
    lab loop;
        put buf.i = value;
        put i = i + 1;
    jump loop ~ i < count;
}


/// @note: Copies forwards (index is incremented). Use for backward moves.
/// @arg dst: Array to be written into.
/// @arg src: Array to take values from.
/// @arg count: Amount of quads to copy over.
/// @tags: mem memory copy forward
fn Mem::CpyF(dst, src, count)
{
    put i = 0;
    lab loop; jump done ~ i == count;
        put dst.i = src.i;
        put i = i + 1;
    jump loop; lab done;
}

/// @note: Copies backwards (index is decremented). Use for forward moves.
/// @arg dst: Array to be written into.
/// @arg src: Array to take values from.
/// @arg count: Amount of quads to copy over.
/// @tags: mem memory copy backward
fn Mem::CpyB(dst, src, count)
{
    put i = count;
    lab loop; jump done ~ i == 0;
        put i = i - 1;
        put dst.i = src.i;
    jump loop; lab done;
}

/// @note: Copies in the correct direction. Use for moves in a buffer.
/// @arg dst: Array to be written into.
/// @arg src: Array to take values from.
/// @arg count: Amount of quads to copy over.
/// @tags: mem memory copy backward forward
fn Mem::Cpy(dst, src, count)
{
    jump done ~ dst == src;
    jump fore ~ dst < src;
    jump back ~ dst > src;

    lab fore; Mem::CpyF(dst, src, count); jump done;
    lab back; Mem::CpyB(dst, src, count); jump done;

    lab done; 
}

/// @note: Copies forwards. Writes first byte of each src quad into dst.
/// @arg dst: Byte array to be written into.
/// @arg src: Quad array to take values from.
/// @arg count: Amount of values to copy over.
/// @tags: mem memory copy backward forward bytes tobytes
fn Mem::ToBytes(dst, src, count)
{
    put i = 0;
    lab loop;
        put (dst+i).0 = (src.i) & 255;
        put i = i + 1;
    jump loop ~ i < count;
}

/// @note: Copies forwards. Writes each byte into a whole quad (rest is set to zeroes).
/// @arg dst: Quad array to be written into.
/// @arg src: Byte array to take values from.
/// @arg count: Amount of values to copy over.
/// @tags: mem memory copy backward forward bytes frombytes toquad
fn Mem::FromBytes(dst, src, count)
{
    put i = 0;
    lab loop;
        put (dst.i) = ((src+i).0) & 255;
        put i = i + 1;
    jump loop ~ i < count;
}


/// @returns: Old end address of the heap.
/// @note: You can use signed values to shrink the heap.
/// @arg inc: The amount of quads to increase the heap by.
/// @tags: mem memory copy heap brk break
fn Mem::SmartBreak(inc)
{
    static 1 ~ curr;

    jump inited ~ curr.0;
        put curr.0 = syscall(SYSCALL::BRK, 0);
    lab inited;

    put old = curr.0;
    put curr.0 = (curr.0) : inc;
    syscall(SYSCALL::BRK, curr.0);
    return old;
}


/// @returns: Index of target in buffer.
/// @note: Performs a linear search.
/// @arg buffer: Array to conduct the search in.
/// @arg target: Value to find.
/// @arg length: Length of array.
/// @arg default: Value to return on a fail.
/// @tags: mem memory search find linear array
fn Mem::Offset(buffer, target, length, default)
    // like `memchr` but returns offset into buffer.
    // if not found, returns default.
{
    put offset = 0;
    lab loop;
        jump missing ~         offset  == length;
        jump found   ~ (buffer.offset) == target;

        put offset = offset + 1;
    jump loop;

lab missing; return default;
lab found;   return offset;
}


/// @returns: Value at the bit in BE order.
/// @arg num: Number to read the bit from.
/// @arg bit: The index of the bit.
/// @tags: mem memory bit bitmask get getbit big bigendian be
fn Mem::GetBitBE(num, bit)
{
    return (num >> (63 - bit)) & 1;
}

/// @returns: Value at the bit in LE order.
/// @note: This is the native x86 order.
/// @arg num: Number to read the bit from.
/// @arg bit: The index of the bit.
/// @tags: mem memory bit bitmask get getbit little littleendian le
fn Mem::GetBitLE(num, bit)
{
    return (num >> bit) & 1;
}


/// @returns: Boolean. TRUE if they are identical, else FALSE.
/// @note: Shortcuts: Not timing secure.
/// @arg a: First array to compare.
/// @arg b: Second array to compare.
/// @arg count: Amount of quads to compare.
/// @tags: mem memory bit bitmask get getbit little littleendian le
fn Mem::Cmp(a, b, count)
{
    put i = 0;
    lab loop;
        jump success ~ i     == count;

        jump fail    ~ (a.i) != (b.i);

        put i = i + 1;
    jump loop;

    lab success;
        return Bool::TRUE;
    lab fail;
        return Bool::FALSE;
}
