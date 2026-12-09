StringRepository :: struct
{
    hash_function: #type (str: string) -> u32 = default_string_hash_function;
    hash_to_string : Table(u32, string);
}
default_string_repository: StringRepository;
#add_context string_repository: *StringRepository;

StringHash :: struct
{
    str: string;
    hash: u32;
}

string_hash :: (str: string) -> StringHash
{
    repository: = get_string_repository();

    hash: u32 = repository.hash_function(str);
    str_ptr, added: = find_or_add(*repository.hash_to_string, hash);
    if added
    {
        str_ptr.* = copy_string(str);
    }
    else
    {
        assert(str_ptr.* == str, "Hash Collision: %(%) vs %(%)", str, hash, str_ptr.*, hash);
    }
    return .{str_ptr.*, hash};
}

reset_string_repository :: ()
{
    repository: = get_string_repository();
    reset_string_repository(repository);
}

reset_string_repository :: (repository: *StringRepository)
{
    for str: repository.hash_to_string
    {
        free(str);
    }
    table_reset_and_free(*repository.hash_to_string);
}

operator == :: (a: StringHash, b: StringHash) -> bool
{
    return a.hash == b.hash;
}

#scope_file

get_string_repository :: () -> *StringRepository
{
    if context.string_repository != null
    {
        return context.string_repository;
    }
    return *default_string_repository;
}

default_string_hash_function :: (str: string) -> u32
{
    return Hash.get_hash(str);
}

get_hash :: (string_hash: StringHash) -> u32
{
    return string_hash.hash;
}

Hash :: #import "Hash";

#poke_name Hash get_hash;