import std/unittest

import immer/immutable

type
  Foo = object
    fieldA*: int

  Bar = ref object
    fieldA*: int

immutableType Foo
immutableType Bar
    
suite "immutable":

  test "basics":

    let y = Foo(fieldA: 33).toImmutable()
    echo "y: ", y

    check not compiles(y.val)
    check not compiles(y.val.fieldA)

  test "wrapper":

