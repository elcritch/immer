
type
  Immutable*[T] = object
    val*: T


when isMainModule:

  type Foo = object
    fieldA*: int

  let x = Immutable[Foo](val: Foo(fieldA: 33))

  echo "x: ", x

