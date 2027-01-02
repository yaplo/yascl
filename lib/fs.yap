
use "lib/uapi.yap"

use "lib/syscall.yap"
use "lib/chunk.yap"
use "lib/bool.yap"
use "lib/dyn.yap"

/// @returns: A quad string as a byte string.
/// @note: Internal function. Supports up to 32768 characters.
/// @tags: path filesystem file storage drive
fn FS::ConvertPath(qpath)
{
    static 4096 ~ bpath;
    Str::ToBytes(bpath, qpath);
    return bpath;
}

/// @returns: -1 on error, else a non-negative file descriptor.
/// @note: Internal function. Uses Sys::TryCall.
/// @arg flags: Access and behavior options, i.e. access mode.
/// @arg mode: Initial permissions.
/// @tags: path filesystem file storage drive open
fn weak FS::Sys::Open(path, flags, mode)
{
    return Sys::TryCall(
        "FS::Sys::Open",
        SYSCALL::OPEN,
        FS::ConvertPath(path),
        flags,
        mode
    );
}

/// @returns: A heap allocated FS::Struct::Stat.
/// @note: Internal function.
/// @arg fd: File descriptor.
/// @tags: path filesystem file storage drive metadata stat stats heap chunk
fn FS::Sys::Stat(fd)
{
    put stat = Chunk::New(FS::Struct::Stat);
    Sys::TryCall("FS::Sys::Stat", SYSCALL::FSTAT, fd, stat);

    return stat;
}


/// @returns: The size of a file in bytes.
/// @note: Internal function. UB on failiure.
/// @tags: path filesystem file storage drive size length len
fn FS::Sys::Size(fd)
{
    put stat = FS::Sys::Stat(fd);
    put size = (stat + FS::Struct::Stat::SIZE).0;
    Chunk::Void(stat);
    return size;
}

/// @note: Uses Sys::TryCall.
/// @tags: path filesystem file storage drive
fn FS::Sys::Close(fd)
{
    return Sys::TryCall(
        "FS::Sys::Close",
        SYSCALL::CLOSE, 
        fd,
    );
}

/// @returns: A boolean if the path is a directory.
/// @note: UB on failiure.
/// @tags: path filesystem file storage drive isdir dir
fn FS::IsDir(path)
{
    put fd = FS::Sys::Open(path, FS::Mode::RDONLY);
    put stat = FS::Sys::Stat(fd);

    put mode = (stat + FS::Struct::Stat::MODE).0;
    put is_dir = (mode & (1 << 14)) != 0;

    Chunk::Void(stat);
    FS::Sys::Close(fd);

    return is_dir;
}

/// @returns: The size of the path in bytes.
/// @note: UB on failiure.
/// @tags: path filesystem file storage drive size length
fn FS::Size(path)
{
    put fd = FS::Sys::Open(path, FS::Mode::RDONLY);
    put size = FS::Sys::Size(fd);
    FS::Sys::Close(fd);
    return size;
}

/// @returns: The contents of a file. Each byte is turned into a quad.
/// @note: UB on failiure.
/// @tags: path filesystem file storage drive read load contents
fn FS::Read(path)
{
    put fd = FS::Sys::Open(path, FS::Mode::RDONLY);
    put size = FS::Sys::Size(fd) + 1;

        // 8 times too big. doesn't matter, will get deallocated anyways.
    put bfile = Chunk::New(size); 
    put qfile = Chunk::New(size);

    Sys::TryCall(
        "FS::Read",
        SYSCALL::READ,
        fd,
        bfile,
        size,
    );

    Mem::FromBytes(qfile, bfile, size);
    Chunk::Void(bfile);
    FS::Sys::Close(fd);
    put qfile.(size - 1) = 0;
    return qfile;
}

/// @arg qfile: A quad stirng.
/// @note: Each character is truncated to one byte.
/// @tags: path filesystem file storage drive
fn FS::Write(path, qfile)
{
    put fd = FS::Sys::Open(path, 
        FS::Mode::WRONLY |
        FS::Mode::CREATE |
        FS::Mode::TRUNC,
        (FS::Permissions::READ_WRITE << 0) |
        (FS::Permissions::READ_WRITE << 3) |
        (FS::Permissions::READ_WRITE << 6)
    );

    put size  = Str::Len(qfile);
    put bfile = Chunk::New(size);

    Mem::ToBytes(bfile, qfile, size);

    put retval = Sys::TryCall(
        "FS::Write",
        SYSCALL::WRITE,
        fd,
        bfile,
        size,
    );

    Chunk::Void(bfile);
    FS::Sys::Close(fd);
}



seq FS::Dir::Ent
{
    NAME, // Str
    TYPE, // FS::Dir::Type
}

seq FS::Dir::Config
{
    // sizeof(linux_dirent) < 300.
    // 300 * 1000 / 8 = 37500
    // assuming a limit 1000 objects per directory
    BUFFER_SIZE = 40000,
}

/// @returns: Record length of the entry.
/// @note: Internal function. Pushes a FS::Dir::Ent to the listing list.
/// @arg only_real_entries: Ignore '.' and '..' if non-zero.
/// @tags: path filesystem file storage drive
fn FS::Dir::ParseDirEnt(buffer, listing, only_real_entries)
{
    put rec_len_ptr = buffer + FS::Struct::Dirent::RECLEN;
    put record_length = (rec_len_ptr.0) & ((1 << 16) - 1);

    // see: https://www.man7.org/linux/man-pages/man2/getdents.2.html
    // for name length computation 
    put name_length = record_length - (2 + FS::Struct::Dirent::NAME);

    put name = Chunk::New(name_length+1);
    put name.name_length = '\0';
    Mem::FromBytes(
        name, 
        buffer + FS::Struct::Dirent::NAME, 
        name_length
    );

    put type_offset = record_length - 1;
    put type = ((buffer + type_offset).0) & 255;

    jump skip_check ~ Bool::Not(only_real_entries & (type == FS::Dir::Type::DIR));
    jump skip ~ (Str::Cmp(name, ".")) | (Str::Cmp(name, ".."));

    lab skip_check;
    put entry = Chunk::New(FS::Dir::Ent);
    put entry.FS::Dir::Ent::NAME = name;
    put entry.FS::Dir::Ent::TYPE = type;
    Dyn::Push(listing, entry);

    lab skip;
    return record_length;
}

/// @returns: Entries of a folder as a dyn on FS::Dir::Ent.
/// @note: Only for backwards compatabillity.
/// @tags: path filesystem file storage drive
fn FS::Dir(path)
{
    return FS::Dir2(path, Bool::FALSE);
}

/// @returns: Entries of a folder as a dyn on FS::Dir::Ent.
/// @note: Only for backwards compatabillity.
/// @arg only_real_entries: Ignore '.' and '..' if non-zero.
/// @tags: path filesystem file storage drive dir listdir contents list
fn FS::Dir2(path, only_real_entries)
{
    jump not_a_dir ~ Bool::Not(FS::IsDir(path));

    put fd = syscall(
        SYSCALL::OPEN, 
        FS::ConvertPath(path),
        FS::Mode::RDONLY,
        0  // irrelevent for open
    );
    jump path_not_exists ~ Sys::Error(fd);

    static FS::Dir::Config::BUFFER_SIZE ~ buffer;
    put buffer_capacity = Sys::TryCall(
        "FS::Dir",
        SYSCALL::GETDENTS,
        fd,
        buffer,
        FS::Dir::Config::BUFFER_SIZE,
    );

    put listing = Dyn::Create();

    put offset = 0;
    lab loop;
        jump done ~ offset == buffer_capacity;
        put offset = offset + FS::Dir::ParseDirEnt(
            buffer + offset, 
            listing,
            only_real_entries
        );

        jump loop;
    lab done;

    FS::Sys::Close(fd);
    return listing;

lab path_not_exists;
lab not_a_dir;
    return Mem::NULL;
}


