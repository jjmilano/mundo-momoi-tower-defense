extends SceneTree

const Store = preload("res://scripts/expedition_store.gd")
var checks := 0
var failures := 0
var path := "user://test_tree_progress_16.json"

func _init() -> void:
	call_deferred("_run")

func check(condition: bool, description: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		printerr("FAIL | " + description)

func _run() -> void:
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path + suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	var store: RefCounted = Store.new(path)
	var preview: Dictionary = store.preview_tree_upgrade("vitalidad")
	check(bool(preview.get("affordable", false)) and int(preview.get("cost", 0)) == 5, "oferta inicial visible y asequible")
	var result: Dictionary = store.purchase_tree_upgrade("vitalidad", "test-transaction-1")
	check(bool(result.get("accepted", false)) and int(result.get("total_light", -1)) == 25, "compra y débito atómicos")
	result = store.purchase_tree_upgrade("vitalidad", "test-transaction-1")
	check(bool(result.get("duplicate", false)) and int(result.get("total_light", -1)) == 25, "reintento idempotente")
	result = store.purchase_tree_upgrade("precision", "test-transaction-1")
	check(not bool(result.get("accepted", true)), "rechaza recibo reutilizado para otra rama")
	var reloaded: RefCounted = Store.new(path)
	check(int(reloaded.tree_progress_state().get("ranks", {}).get("vitalidad", 0)) == 1, "rango persistido")
	var snapshot: Dictionary = reloaded.build_run_snapshot([{"roster_instance_id": "test-archer", "definition_id": "archer"}, {"roster_instance_id": "test-mage", "definition_id": "mage"}])
	check(is_equal_approx(float(snapshot.get("tree_progress_modifiers", {}).get("core_health_multiplier", 0.0)), 1.05), "la mejora llega al snapshot de combate")
	var legacy: Dictionary = reloaded.data.duplicate(true)
	legacy.erase("tree_progress")
	check(reloaded.valid_profile(legacy), "perfil anterior sin árbol sigue siendo válido")
	reloaded.data["light"] = 0
	result = reloaded.purchase_tree_upgrade("precision", "test-insufficient")
	check(not bool(result.get("accepted", true)) and result.get("reason") == "insufficient_light", "no compra sin luz suficiente")
	result = reloaded.award_run_result("test-run-defeat", {"won": false})
	check(bool(result.get("accepted", false)) and not result.get("gem_reward", {}).is_empty(), "recompensa inicial entrega gemas también en derrota")
	var gems: Array = reloaded.available_gems()
	check(gems.size() == 3, "las tres gemas iniciales están en inventario")
	if not gems.is_empty():
		var gem_id: String = str(gems[0].get("instance", {}).get("instance_id", ""))
		var equipped: Dictionary = reloaded.socket_gem("archer", gem_id, "test-socket")
		check(bool(equipped.get("accepted", false)), "se puede equipar una gema")
		snapshot = reloaded.build_run_snapshot([{"roster_instance_id": "test-archer", "definition_id": "archer"}])
		check(not snapshot.get("gem_loadouts", {}).get("archer", {}).is_empty(), "gema equipada incluida en combate")
	result = reloaded.award_run_result("test-run-victory", {"won": true, "sanctuary_id": "glade"})
	check(bool(result.get("accepted", false)) and result.get("newly_unlocked_sanctuary_id") == "autumn", "victoria desbloquea segundo santuario")
	check(reloaded.select_sanctuary("autumn"), "se puede seleccionar el segundo santuario")
	var final_load: RefCounted = Store.new(path)
	check(final_load.get_sanctuary_state().get("selected_id") == "autumn" and final_load.available_gems().size() == 3, "santuario y gemas persisten al recargar")
	var count: int = int(final_load.collection_state().get("discovered_count", 0))
	if count >= 3:
		var before_light: int = int(final_load.data.light)
		var claim: Dictionary = final_load.claim_collection_milestone("3")
		check(bool(claim.get("accepted", false)) and int(final_load.data.light) == before_light + 5, "el hito de colección acredita luz")
		claim = final_load.claim_collection_milestone("3")
		check(bool(claim.get("duplicate", false)) and int(final_load.data.light) == before_light + 5, "el hito no se cobra dos veces")
		var claim_reload: RefCounted = Store.new(path)
		check("3" in claim_reload.collection_state().get("claimed_milestones", []), "el hito queda guardado")
	check(not bool(final_load.claim_collection_milestone("12").get("accepted", true)), "un hito no descubierto no da premio")
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(path + suffix): DirAccess.remove_absolute(ProjectSettings.globalize_path(path + suffix))
	print("RESULT | %s | %d checks" % ["PASS" if failures == 0 else "FAIL", checks])
	quit(0 if failures == 0 else 1)
