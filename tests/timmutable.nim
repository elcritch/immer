import std/unittest

import immer/immutable


suite "immutable":

  test "basics":
    type Foo = object
      fieldA*: int

    let x = Immutable[Foo](val: Foo(fieldA: 33))
    echo "x: ", x

    let y = Foo(fieldA: 33).toImmutable()
    echo "y: ", y

