import std/unittest

import immer/immutable

type
  Foo = object
    fieldA*: int

  Bar = ref object
    fieldA*: int

  BazFoo = object
    fieldB*: Foo

  BazBar = object
    fieldB*: Bar

proc `=copy`*(a: var Foo; b: Foo) =
  # do nothing for self-assignments:
  `=destroy`(a)
  echo "copy foo: ", b.fieldA
  a.fieldA = b.fieldA



immutable Foo
immutable Bar
immutable BazFoo
immutable BazBar

suite "immutable types":
  test "isObj":

    check isObj(int) == false
    check isObj(Foo) == true
    check isObj(BazFoo) == true
    check isObj(BazBar) == true

  test "hasMut":
    check hasMut(int) == false
    check hasMut(Foo) == false
    check hasMut(BazFoo) == false
    check hasMut(BazBar) == true


suite "immutable":
  test "basics":

    let y = Foo(fieldA: 33).toImmutable()
    echo "y: ", y

    check not compiles(y.val)
    check not compiles(y.val.fieldA)

    #y.fieldA = 30
    check not compiles(y.fieldA = 10)
    check y.fieldA == 33

  test "wrapper":

    let x = toImmutable(BazFoo(fieldB: Foo(fieldA: 11)))

    check not compiles(x.val)
    check not compiles(x.val.fieldA)

    #y.fieldA = 30
    check x.fieldB is Immutable[Foo]
    check x.fieldB.fieldA == 11

  test "wrapper cursor":

    var x = toImmutable(BazFoo(fieldB: Foo(fieldA: 13)))
    check x.toCursor.fieldB.fieldA == 13
    echo "..."
    let y = x.toCursor.fieldB
    echo "Y: ", typeof(y)
    echo "Y: ", y

    #echo typeof x{fieldB}
    echo typeof x{fieldB.fieldA}

    let z = x{fieldB.fieldA}
    echo "Z: ", z


