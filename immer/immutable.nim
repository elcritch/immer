import std/[macros, typetraits]

type
  Immutable*[T] = object
    val: T

  ImmutableCursor*[T] = object
    val {.cursor.}: T

proc `=destroy`*[T](x: var ImmutableCursor[T]) =
  echo "destroy: ImmutableCursor: ", x

proc `=wasMoved`*[T](x: var ImmutableCursor[T]) =
  echo "wasMoved: ImmutableCursor: ", x

proc `=copy`*[T](a: var ImmutableCursor[T]; b: ImmutableCursor[T]) =
  echo "copy: ImmutableCursor: ", b

proc `=sink`*[T](a: var ImmutableCursor[T]; b: ImmutableCursor[T]) =
  # move assignment, optional.
  # Compiler is using `=destroy` and `copyMem` when not provided
  echo "sink: ImmutableCursor: ", b
  `=destroy`(a)
  a.val = b.val

proc `=dup`*[T](a: ImmutableCursor[T]): ImmutableCursor[T] {.nodestroy.} =
  echo "dup: ImmutableCursor: ", a

proc toImmutable*[T](val: sink T): Immutable[T] =
  result = Immutable[T](val: val)

template toImmutableCursor*[T](val: T): ImmutableCursor[T] =
  result = ImmutableCursor[T](val: val)

proc `{}`*[T](imm: Immutable[T]): ImmutableCursor[T] =
  result = ImmutableCursor[T](val: imm.val)

proc getField(field: NimNode): tuple[name: NimNode, typ: NimNode, isPublic: bool] =
  field.expectKind(nnkIdentDefs)
  result.typ = field[1]
  if field[0].kind == nnkPostfix:
    result.isPublic = true
    result.name = field[0][1]

proc isObj*[T](tp: typedesc[T]): bool {.compileTime.} =
  when T is ref:
    return true
  elif T is object or T is ref or T is tuple:
    return true
  else:
    return false

proc hasMut*[T](tp: typedesc[T]): bool {.compileTime.} =
  when T is ref:
    return true
  elif T is object or T is ref or T is tuple:
    var obj: T
    for v in fields(obj):
      echo "V: ", typeof(v)
      if hasMut(typeof(v)):
        return true

template immRetType*(tp: typed): auto =
  when tp is object or tp is ref or tp is tuple:
    Immutable[tp]
  else:
    tp

template setImmutable*[R, T](ret: var R, val: T) =
  when T is object or T is ref:
    ret = toImmutable(val)
  else:
    ret = val

macro immutable*(tp: typed) =
  echo "\nImmutable Type: ", tp.treeRepr

  let td = tp.getImpl()
  #echo "Immutable Type:impl: ", td.treeRepr
  td.expectKind(nnkTypeDef)
  var recList = td[2]
  if recList.kind == nnkRefTy:
    recList = recList[0][2]
  elif recList.kind == nnkObjectTy:
    recList = recList[2]
  else:
    error("unexpected type: " & recList.repr)

  #echo "Immutable Type:recList: ", recList.treeRepr
  var childImmutes = newStmtList()
  var getters = newStmtList()

  for identDef in recList:
    #echo "Immutable Type:identDef : ", identDef .treeRepr
    let field = identDef.getField()
    echo "Field: ", field
    let id = field.name
    let idCur = ident(id.strVal & "Cur")
    let ftp = field.typ
    echo "ID: ", id.treeRepr
    echo "FTP: ", ftp.treeRepr
    if field.isPublic:
      getters.add quote do:
        when isObj(typeof(`ftp`)):
          proc `id`*(imm: Immutable[`tp`]): Immutable[`ftp`] =
            result = toImmutable(imm.val.`id`)
          proc `id`*(imm: ImmutableCursor[`tp`]): ImmutableCursor[`ftp`] =
            result = ImmutableCursor[`ftp`](val: imm.val.`id`)
        else:
          proc `id`*(imm: Immutable[`tp`]): `ftp` =
            result = imm.val.`id`
          proc `id`*(imm: ImmutableCursor[`tp`]): `ftp` =
            result = imm.val.`id`

  result = newStmtList(getters)
  echo "RESULTS:\n", result.repr()
