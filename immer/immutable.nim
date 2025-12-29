import std/[macros, typetraits]

type
  Immutable*[T] = object
    val: T

proc toImmutable*[T](val: sink T): Immutable[T] =
  result = Immutable[T](val: val)

proc getField(field: NimNode): tuple[name: NimNode, typ: NimNode, isPublic: bool] =
  field.expectKind(nnkIdentDefs)
  result.typ = field[1]
  if field[0].kind == nnkPostfix:
    result.isPublic = true
    result.name = field[0][1]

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
    let ftp = field.typ
    echo "ID: ", id.treeRepr
    echo "FTP: ", ftp.treeRepr
    if field.isPublic:
      getters.add quote do:
        when `ftp` is object or `ftp` is ref:
          static: echo "FTP IS OBJ"
          proc `id`*(imm: Immutable[`tp`]): Immutable[`ftp`] =
            toImmutable(imm.val.`id`)
        else:
          static: echo "FTP IS NOT OBJ"
          proc `id`*(imm: Immutable[`tp`]): `ftp` =
            imm.val.`id`

  result = newStmtList(getters)
  echo "RESULTS:\n", result.repr()
