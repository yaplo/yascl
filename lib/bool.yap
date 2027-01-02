
seq Bool
{
    FALSE,
    TRUE,
}

/// @note: Does not negate all bits! Bools only.
/// @tags: bool boolean negate invert not operation
fn Bool::Not(x)
{
    return x ^ Bool::TRUE;
}

