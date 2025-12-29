import std/[macros, typetraits]

type
  Immutable*[T] = object
    val: T

  ImmutableCursor[T] = object
    val {.cursor.}: T

proc toImmutable*[T](val: sink T): Immutable[T] =
  Immutable[T](val: val)

template toImmutableCursor[T](val: T): ImmutableCursor[T] =
  ImmutableCursor[T](val: val)

proc toCursor[T](imm: Immutable[T]): ImmutableCursor[T] =
  result = ImmutableCursor[T](val: imm.val)

proc getField(field: NimNode): tuple[name: NimNode, typ: NimNode, isPublic: bool] =
  field.expectKind(nnkIdentDefs)
  result.typ = field[1]
  if field[0].kind == nnkPostfix:
    result.isPublic = true
    result.name = field[0][1]

proc immIsObj*[T](tp: typedesc[T]): bool {.compileTime.} =
  when T is ref:
    return true
  elif T is object or T is ref or T is tuple:
    return true
  else:
    return false

proc immHasMut*[T](tp: typedesc[T]): bool {.compileTime.} =
  when T is ref:
    return true
  elif T is object or T is ref or T is tuple:
    var obj: T
    for v in fields(obj):
      echo "V: ", typeof(v)
      if immHasMut(typeof(v)):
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

proc fromImmutableCursor*[T](imm: ImmutableCursor[T]): immRetType(T) =
  when immHasMut(imm):
    result = Immutable[T](val: imm.val)
  else:
    result = imm.val

proc fromImmutableCursor*[T](imm: T): T =
  result = imm

macro `{}`*[T](imm: Immutable[T], x: untyped): auto =
  echo "REF: ", x.treeRepr
  result = newStmtList()

  var parent = x
  while parent.len() > 0 and parent[0].kind == nnkDotExpr:
    parent = parent[0]

  let y = parent[0]
  let z = quote do: toCursor(`imm`)
  parent[0] = newTree(nnkDotExpr, z, y)
  result = quote do: fromImmutableCursor(`parent`)

  echo "RESULT: ", result.treeRepr
  echo "RESULT:code: ", result.repr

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
        when immIsObj(typeof(`ftp`)):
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
