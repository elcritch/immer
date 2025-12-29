import std/[macros, typetraits]

type
  Immutable*[T] = object
    val: T

proc toImmutable*[T](val: sink T): Immutable[T] =
  result = Immutable[T](val: val)

macro immutable*(x: typed) =
  echo "Immutable Type: ", x.treeRepr
  echo "Immutable Type:impl: ", x.getImpl.treeRepr

