class_name ResourceSupply
extends RefCounted
## 资源供给数据

var production_supply: float = 0.0
var import_supply: float = 0.0


func total_supply() -> float:
	return production_supply + import_supply
