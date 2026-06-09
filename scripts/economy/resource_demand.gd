class_name ResourceDemand
extends RefCounted
## 资源需求数据

var population_demand: float = 0.0
var industrial_demand: float = 0.0
var construction_demand: float = 0.0


func total_demand() -> float:
	return population_demand + industrial_demand + construction_demand
