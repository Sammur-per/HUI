class_name FoxWorldManager
extends Node
## A session composition root, not an Autoload or a playable forest.
signal context_ready
const ROLES := ["RegionManager", "FoxController", "CameraController", "AnimalBehaviorSystem", "InteractionSystem", "PerceptionSystem", "WeatherSystem", "TimeSystem", "AudioEnvironmentSystem", "KnowledgeSystem", "WorldMapSystem", "ReturnSystem"]
var contracts: FoxWorldContracts
var resources: FoxWorldAssetAccess
var session: FoxWorldSession
var save_system: FoxWorldSaveStore
var diagnostics: Array[String] = []
var _systems: Dictionary = {}
var _pack: HuiAssetPack

func boot(pack: HuiAssetPack = null, configuration: FoxWorldContracts = null, slot := "foundation", subdirectory := "") -> bool:
	var next_pack := pack if pack != null else HuiAssetPack.new()
	var next_contracts := configuration.detached_copy() if configuration != null else FoxWorldContracts.new()
	var next_resources := FoxWorldAssetAccess.new(next_pack, next_contracts)
	diagnostics = next_resources.errors.duplicate()
	if not diagnostics.is_empty():
		return false
	if not _systems.is_empty():
		diagnostics = ["manager: stop registered systems before replacing context"]
		return false
	var next_session := FoxWorldSession.new(next_contracts)
	if not next_session.last_errors.is_empty():
		diagnostics = next_session.last_errors.duplicate()
		return false
	var next_save := FoxWorldSaveStore.new(next_session, slot, subdirectory)
	if next_save.read_only:
		diagnostics = ["manager: invalid save namespace"]
		return false
	_pack = next_pack
	contracts = next_contracts
	resources = next_resources
	session = next_session
	save_system = next_save
	context_ready.emit()
	return true

func context() -> Dictionary:
	return {"manager": self, "resources": resources, "session": session, "save_system": save_system,
		"world_configuration": contracts.documents.duplicate(true) if contracts != null else {}}

func register_system(role: String, component: Node) -> bool:
	if role not in ROLES or session == null or _systems.has(role) or not is_instance_valid(component) or not component.has_method("configure_world"):
		return false
	_systems[role] = component
	component.call("configure_world", context())
	return true

func unregister_system(role: String) -> void:
	var component: Node = _systems.get(role)
	if is_instance_valid(component) and component.has_method("stop_world"):
		component.call("stop_world")
	_systems.erase(role)

func stop_systems() -> void:
	for role: String in _systems.keys():
		unregister_system(role)

func _exit_tree() -> void:
	stop_systems()
