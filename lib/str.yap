

use "lib/mem.yap"
use "lib/chunk.yap"
use "lib/float.yap"
use "lib/arena.yap"

/// @returns: Length of a string.
/// @arg str: quad cstring.
/// @tags: string str len size length cstring
fn Str::Len(str)
{
    put len = 0;
    lab loop;
        jump done ~ (str.len) == 0;

        put len = len + 1;

        jump loop;
    lab done;
    return len;
}

/// @returns: Bool::TRUE if strings are identical, else Bool::FALSE.
/// @arg a: quad cstring.
/// @arg b: quad cstring.
/// @tags: string str compare cmp strcmp isequal equal cstring
fn Str::Cmp(a, b)
{
    lab loop;
        jump unequal ~ (a.0) != (b.0);

        jump equal   ~ (a.0) == 0;

        put a = a : 1;
        put b = b : 1;
    jump loop;

    lab equal;
    return Bool::TRUE;

    lab unequal;
    return Bool::FALSE;
}

/// @returns: Heap quad cstring
/// @arg str: quad cstring.
/// @tags: string str heap chunk copy copystr cstring
fn Str::Copy(str)
{
    put len = Str::Len(str)+1;
    put new = Chunk::New(len);
    Mem::Cpy(new, str, len);
    return new;
}

/// @returns: Arena heap cstring.
/// @arg str: quad cstring.
/// @arg ar: Arena.
/// @tags: string str cstring
fn Str::ArCopy(ar, str)
{
    put len = Str::Len(str)+1;
    put new = Arena::New(ar, len);
    Mem::Cpy(new, str, len);
    return new;
}

/// @returns: number encoded as a static buffer cstring.
/// @note: Supports up to base 36.
/// @arg numb: unsigned integer.
/// @arg base: unsigned integer.
/// @tags: string str cstring format int convert uint
fn Str::FromIntBase(numb, base)
{
    static 256 ~ buffer;
    put buffer.255 = '\0';

    put i = 255;

    put number_chars = "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ";

    lab loop;
        put i        = i - 1;
        put buffer.i = number_chars.(numb % base);
        put numb     = numb / base;
    jump loop ~ numb;

    return buffer : i;
}

/// @returns: number encoded as a static buffer cstring.
/// @note: Supports up to base 36.
/// @arg numb: signed integer.
/// @arg base: unsigned integer.
/// @tags: string str cstring format int convert uint
fn Str::FromSignedBase(numb, base)
{
    jump positive ~ Mem::GetBitBE(numb, 0) ^ 1;

    put numb   = 0 - numb;
    put buffer = Str::FromIntBase(numb, base) - 8;
    put buffer.0 = '-';
    return buffer;

    lab positive;
    return Str::FromIntBase(numb, base);
}

/// @returns: Unsigned integer.
/// @note: Supports up to base 36. Can overflow; base is unchecked. Supports lowercase.
/// @arg str: quad cstring.
/// @tags: string str int format toint cstring
fn Str::ToIntBase(str, base)
{
    // supports digits: 0-9, A-Z, a-z
    put numb = 0;

    lab loop;
        put char = str . 0;
        put str  = str : 1;
        jump done ~ char == '\0';

        jump numeral ~ (char - '0') < (('9' - '0') + 1);
        jump upper   ~ (char - 'A') < (('Z' - 'A') + 1);
        jump lower   ~ (char - 'a') < (('z' - 'a') + 1);

        jump loop;

    lab numeral; put digit = (char - '0')     ; jump final;
    lab upper  ; put digit = (char - 'A') + 10; jump final;
    lab lower  ; put digit = (char - 'a') + 10; jump final;

    lab final;
        put numb = (numb * base) + digit;
        jump loop;

    lab done;

    return numb;
}

/// @returns: Unsigned integer from decimal cstr.
/// @note: Can overflow; base is unchecked.
/// @arg str: quad cstring.
/// @tags: string str cstring decimal int uint convert format
fn Str::ToInt  (str) { return Str::ToIntBase  (str, 10); }


/// @returns: unsigned number encoded as a static buffered cstring.
/// @note: Decodes from decimal.
/// @arg int: unsigned integer.
/// @tags: string str cstring format int convert uint convert format
fn Str::FromInt(int) { return Str::FromIntBase(int, 10); }

/// @returns: Signed integer from decimal cstr.
/// @note: Can overflow; base is unchecked.
/// @arg str: quad cstring.
/// @tags: string str cstring signed int convert format
fn Str::ToSigned(str)
{
    put numb = 0;

    put sign = 1;

    put char = str.0;

    jump positive ~ char != '-';
        put sign = 0 - 1;
        put str = str : 1;

    lab positive;
    return Str::ToInt(str) * sign;
}

/// @note: Copies forwards. Writes first byte of each src quad into dst.
/// @arg bstr: Byte array to be written into.
/// @arg qstr: Quad cstring to take values from.
/// @tags: string str cstring mem memory copy backward forward bytes tobytes
fn Str::ToBytes(bstr, qstr)
{
    Mem::ToBytes(
        bstr, 
        qstr,
        Str::Len(qstr),
    );
}


/// @returns: Difference at the last checked quad. Zero if input strings are equal.
/// @note: Stops checking if alpha is 0 or alpha and omega are not equal.
/// Use Str::Cmp for comparissons.
/// @arg alpha: Quad cstring.
/// @arg omega: Quad cstring.
/// @tags: string str diff cmp compare
fn Str::Diff(alpha, omega)
{
    put i = 0;
    lab loop;
        jump done ~ (alpha.i) != (omega.i);
        jump done ~ (alpha.i) == 0;

        put i = i + 1;
        jump loop;
    lab done;

    return ((alpha.i) - (omega.i));
}


/// @returns: Pointer to the character after the new null character.
/// @note: Changes the first occurence of a character in a quad cstring to a
/// null character. Usefull for splitting a cstring with character delimiters.
/// Will buffer overflow if the character is not there.
/// @arg buffer: Quad cstring.
/// @arg delim: Quad character.
/// @tags: string str split delim delimiter token
fn Str::Token(buffer, delim)
{
    put i = 0;
    lab loop;
        put char = buffer.i;
        jump done ~ char == delim;

        put i = i + 1;
        jump loop;
    lab done;

    put buffer.i = '\0';
    return buffer : (i + 1);
}


/// @returns: Boolean.
/// @arg char: Quad character.
/// @tags: string str character char isdigit number isnumber
fn Str::IsDigit(char)
{
    return (('0' - 1) < char) & 
           (('9' + 1) > char);
}

/// @returns: Boolean: is the character alphabetic?
/// @note: case-insensitive.
/// @arg char: Quad character.
/// @tags: string str character char isalpha alpha alphabet alphabetical isletter letter
fn Str::IsAlpha(char)
{
    return 
        (
            (('a' - 1) < char) & 
            (('z' + 1) > char) 
        ) | (
            (('A' - 1) < char) & 
            (('Z' + 1) > char)
        );
}

/// @returns: Boolean.
/// @arg str: Quad cstring.
/// @tags: string str cstring isdigit number isnumber
fn Str::IsNumber(str)
{
    put i = 0;
    put flag = Bool::TRUE;

    lab loop;
        put char = str.i;
        jump done ~ char == '\0';
        put flag = flag & Str::IsDigit(char);
        put i = i + 1;
        jump loop;
    lab done;

    return flag;
}



/// @returns: Pointer to the end of the buffer.
/// @note:   Buffer overflow possible.
/// @arg buffer: Buffer to write a quad cstring into.
/// @arg pattern: Formatting buffer.
/// %d -> uint decimal, %D -> signed int decimal, %c -> quad char, %b -> binary,
/// %s -> quad cstring, %f -> float64.
/// @arg args: Formatting arguments.
/// @tags: string str cstring format debug print fmt
fn weak Str::Format(buffer, pattern, args)
{
    lab loop;
        put char = pattern.0; put pattern = pattern : 1;

        jump done    ~ char == 0;
        jump special ~ char == '%';

        put buffer.0 = char;
        put buffer = buffer : 1;
        jump loop;

    lab special;
        put char = pattern.0; put pattern = pattern : 1;

        jump perc   ~ char == '%';
        jump digits ~ char == 'd';
        jump signed ~ char == 'D';
        jump char   ~ char == 'c';
        jump binary ~ char == 'b';
        jump string ~ char == 's';
        jump float  ~ char == 'f';
        jump loop;

    lab perc;
        put buffer.0 = char;
        put buffer = buffer : 1;
        jump loop;

    lab digits;
        put subbuffer = Str::FromIntBase(args.0, 10);
        put args = args : 1;
        jump handle_subbuffer;

    lab signed;
        put subbuffer = Str::FromSignedBase(args.0, 10);
        put args = args : 1;
        jump handle_subbuffer;

    lab binary;
        put subbuffer = Str::FromIntBase(args.0, 2);
        put args = args : 1;
        jump handle_subbuffer;

    lab string;
        put subbuffer = args.0;
        put args = args : 1;
        jump handle_subbuffer;

    lab float;
        // TODO: implemented dynamic digits
        put subbuffer = Float::ToStr(args.0, 6);
        put args = args : 1;
        jump handle_subbuffer;

    lab handle_subbuffer;
        put len = Str::Len(subbuffer);
        Mem::CpyF(buffer, subbuffer, len);
        put buffer = buffer : len;

        jump loop;

    lab char;
        put buffer.0 = args.0;
        put args   = args   : 1;
        put buffer = buffer : 1;
        jump loop;

    lab done;
        put buffer.0 = 0;

        return buffer;
}


