use "lib/chunk.yap"
use "lib/bool.yap"

seq Dyn::Config
{
    DEFAULT_CAPACITY = 0x10,
}

seq Dyn
{
    SIZE,
    CAPACITY,
    CONTAINER,
}

/// @returns: Current size of a dynamic list.
/// @note: Not capacity!
/// @tags: list dyn array vector vec len length size
fn Dyn::Size(list)
{
    return list.Dyn::SIZE;
}

/// @returns: Shorthand for get/set access of a dynamic list.
/// @tags: list dyn array vector vec get set ptr access
fn Dyn::Ptr(list)
{
    return list.Dyn::CONTAINER;
}

/// @returns: A new dynamic list.
/// @note: Starting capacity is Dyn::Config::DEFAULT_CAPACITY.
/// @tags: list dyn array vector vec chunk heap
fn Dyn::Create()
{
    put list = Chunk::New(Dyn);
    put list.Dyn::SIZE      = 0;
    put list.Dyn::CAPACITY  = Dyn::Config::DEFAULT_CAPACITY;
    put list.Dyn::CONTAINER = Chunk::New(Dyn::Config::DEFAULT_CAPACITY);
    return list;
}

/// @returns: A shallow copy of a dynamic list.
/// @arg src: List to copy.
/// @tags: list dyn array vector vec chunk heap
fn Dyn::Copy(src)
{
    put ptr = Dyn::Ptr(src);

    put dst = Dyn::Create();
    put dst.Dyn::SIZE      = Dyn::Size(src);
    put dst.Dyn::CAPACITY  = Chunk::Size(ptr);
    put dst.Dyn::CONTAINER = Chunk::Copy(ptr);

    return dst;
}

/// @note: Frees both the backing buffer and the container.
/// @tags: list dyn array vector vec chunk heap free
fn Dyn::Void(list)
{
    Chunk::Void(list.Dyn::CONTAINER);
    Chunk::Void(list);
}

/// @returns: If a resize was performed / if the new caps was valid.
/// @note: A cap is valid if it is non-zero and larger than the current size.
/// @arg cap: The new capacity for the list.
/// @tags: list dyn array vector vec resize recap grow
fn Dyn::Recap(list, cap)
{
    jump invalid ~ cap == 0;
    jump invalid ~ cap < list.Dyn::SIZE;

    put container = Chunk::New(cap);

    Mem::Cpy(
        container,
        list.Dyn::CONTAINER,
        list.Dyn::SIZE,
    );

    Chunk::Void(list.Dyn::CONTAINER);

    put list.Dyn::CAPACITY  = cap;
    put list.Dyn::CONTAINER = container;

    return Bool::TRUE;

lab invalid;
    return Bool::FALSE;
}

/// @note: Increases the size of a list by 1 and performs a Dyn::Recap if needed.
/// @tags: list dyn array vector vec grow
fn Dyn::Inc(list)
{
    put capa = list.Dyn::CAPACITY;
    put size = Dyn::Size(list);
    put bigg = capa << 1;

    jump fine ~ capa > size;
        Dyn::Recap(list, bigg); 
    lab fine; 

    put list.Dyn::SIZE = size + 1;
    return size;
}

/// @returns: Boolean success.
/// @note: Only failure is bounds violation.
/// @tags: list dyn array vector vec insert
fn Dyn::Insert(list, index, elem)
{
    jump out_of_bounds ~ index > (list.Dyn::SIZE);
    Dyn::Inc(list);
    put pos = Dyn::Ptr(list) : index;

    Mem::CpyB(
        pos : 1, pos,
        Dyn::Size(list) - index,
    );

    put (list.Dyn::CONTAINER).index = elem;

    return Bool::TRUE;
lab out_of_bounds;
    return Bool::FALSE;
}



/// @returns: Boolean success.
/// @note: Only failure is bounds violation.
/// @tags: list dyn array vector vec remove erase removeat delete deleteat
fn Dyn::Erase(list, index)
    // returns success.
    // only failure is bounds violation. 
{
    jump out_of_bounds ~ Dyn::Size(list) == 0;
    put new_size = (list.Dyn::SIZE) - 1;
    put pos = Dyn::Ptr(list) : index;

    Mem::CpyF(
        pos, pos : 1,
        new_size - index,
    );

    put list.Dyn::SIZE = new_size;
    
    return Bool::TRUE;
lab out_of_bounds;
    return Bool::FALSE;
}

/// @note: Pushes a value to end of list.
/// @arg elem: Value to push.
/// @tags: list dyn array vector vec push append add insert stack addfirst
fn Dyn::Push(list, elem)
{
    put idx = Dyn::Inc(list);
    put Dyn::Ptr(list).idx = elem;
}

/// @returns: The removed element.
/// @note: Pop from end of list. Returns Mem::NULL if the list is empty.
/// @tags: list dyn array vector vec pop stack removelast
fn Dyn::Pop(list)
{
    jump empty ~ (list.Dyn::SIZE) == 0;

    put new_size = (list.Dyn::SIZE) - 1;
    put elem = Dyn::Ptr(list).new_size;
    put list.Dyn::SIZE = new_size;

    return elem;

lab empty;
    return Mem::NULL;
}

/// @note: TODO: THIS IS CURRENTLY BROKEN FOR EMPTY LISTS!
/// @arg list: The list to which the elements will be appended to.
/// @arg other: The list which whose values are appended and remains unchanged.
/// @tags: list dyn array vector vec concat addall extend
fn Dyn::Merge(list, other)
{
    put list_size  = Dyn::Size(list);
    put other_size = Dyn::Size(other);

    put new_size = list_size + other_size;
    Dyn::Recap(list, new_size);

    Mem::Cpy(
        Dyn::Ptr(list ) : Dyn::Size(list ),
        Dyn::Ptr(other),  Dyn::Size(other),
    );

    put list.Dyn::SIZE = new_size;
}


