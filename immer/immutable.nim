
type
  Immutable*[T] = object
    val*: T


proc toImmutable*[T](val: sink T): Immutable[T] =
  result = Immutable[T](val: val)

when isMainModule:

  type Foo = object
    fieldA*: int

  let x = Immutable[Foo](val: Foo(fieldA: 33))
  echo "x: ", x

  let y = Foo(fieldA: 33).toImmutable()
  echo "y: ", y

