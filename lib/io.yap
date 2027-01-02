

use "lib/syscall.yap"

seq IO::STD
{
    IN  = 0,
    OUT = 1,
    ERR = 2,
}

/// @arg fd: File descriptor.
/// @arg qstr: Quad string. Each value is truncated to a byte.
/// @arg len: Amount of values to write.
/// @tags: io write print
fn IO::Write(fd, qstr, len)
{
	put bstr = Chunk::New(len);
    Mem::ToBytes(bstr, qstr, len);
    syscall(SYSCALL::WRITE, fd, bstr, len);
    Chunk::Void(bstr);
}

/// @arg str: cstring.
/// @tags: io write print
fn IO::Print(str)
{
    put len = Str::Len(str);
    IO::Write(IO::STD::OUT, str, len);
}

/// @note: Writes into stderr.
/// @arg str: cstring.
/// @tags: io write print error
fn IO::Error(str)
{
    put len = Str::Len(str);
    IO::Write(IO::STD::ERR, str, len);
}

/// @note: Exits the program.
/// @arg code: Exit code. Use 0 for a non-error exit.
/// @arg msg: cstring message for stderr.
/// @tags: io write print error exit crash stop quit
fn IO::ExitStatus(msg, code)
{
    IO::Error(msg);
    syscall(SYSCALL::EXIT, code);
}

/// @note: Exits the program with status 1.
/// @arg msg: cstring message for stderr.
/// @tags: io write print error exit crash stop quit
fn IO::Exit(msg)
{
    IO::ExitStatus(msg, 1);
}



