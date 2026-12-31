#!/usr/bin/env bash
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
GODOT_BIN="${GODOT_BIN:-godot}"

# Local checks remain complete. In CI, mandatory 'data' runs independently.
if [[ "${RAVEN_SKIP_DATA_CHECKS:-0}" != "1" ]]; then
  bash "$ROOT/scripts/check_data.sh"
fi

run_check() {
	local stage="$1" expected="$2"
	shift 2
	local output
	output="$("$GODOT_BIN" --headless --path "$ROOT" "$@" 2>&1)" || { printf '%s\n' "$output"; return 1; }
	if [[ -n "$expected" && "$output" != *"$expected"* ]]; then
		printf 'ERROR: %s did not produce expected output: %s\n' "$stage" "$expected" >&2
		printf '%s\n' "$output" >&2
		return 1
	fi
	if [[ "$output" == *"res://addons/vn_studio/res:"* || "$output" == *"Failed loading resource: res://addons/vn_studio/"* ]]; then
		printf 'ERROR: %s reported a broken VN Studio plugin path\n' "$stage" >&2
		printf '%s\n' "$output" >&2
		return 1
	fi
	if [[ "$output" == *"SCRIPT ERROR:"* ]]; then
		printf 'ERROR: %s reported a Godot script error\n' "$stage" >&2
		printf '%s\n' "$output" >&2
		return 1
	fi
	printf '%s passed.\n' "$stage"
}

run_check 'Project import' '' --editor --quit
run_check 'VN Studio Legacy Viewer synthetic' 'Raven VN Studio read-only legacy viewer smoke passed' --script res://tests/raven/vn_studio_legacy_smoke.gd --quit-after 120
run_check 'VN Studio draft overlay round-trip' 'Raven VN Studio draft overlay round-trip smoke passed' --script res://tests/raven/vn_studio_drafts_smoke.gd --quit-after 120
run_check 'VN Studio character catalog' 'Raven VN Studio character library smoke passed' --script res://tests/raven/vn_studio_catalog_smoke.gd --quit-after 120
run_check 'VN Studio story graph' 'Raven VN Studio story graph smoke passed' --script res://tests/raven/vn_studio_story_graph_smoke.gd --quit-after 120
run_check 'VN Studio conversion dry-run and export' 'Raven VN Studio migration dry-run and immutable export smoke passed' --script res://tests/raven/vn_studio_migration_smoke.gd --quit-after 120
run_check 'VN Studio legacy save position and semantic diff' 'Raven VN Studio old-save position inspection smoke passed' --script res://tests/raven/vn_studio_save_position_smoke.gd --quit-after 120
run_check 'VN Studio semantic replay parity' 'Raven VN Studio data semantic parity replay smoke passed' --script res://tests/raven/vn_studio_story_semantics_smoke.gd --quit-after 120
run_check 'VN Studio Raven Manor authoring' 'Raven VN Studio local story authoring and safe export smoke passed' --script res://tests/raven/vn_studio_raven_story_smoke.gd --quit-after 120
run_check 'VN Studio VNS5-06A Story Map' 'Raven VN Studio VNS5-06A Story Map draft and immutable routes smoke passed' --script res://tests/raven/vn_studio_raven_graph_smoke.gd --quit-after 240
run_check 'VN Studio VNS5-06B new scene and dialogue authoring' 'Raven VN Studio VNS5-06B new scene and dialogue draft authoring smoke passed' --script res://tests/raven/vn_studio_new_scenes_lines_smoke.gd --quit-after 240
run_check 'VN Studio VNS5-12 branch-and-FX draft demo' 'Raven VN Studio three-way branch-and-FX draft-only demo smoke passed' --script res://tests/raven/vn_studio_branch_demo_smoke.gd --quit-after 240
run_check 'VN Studio VNS5-09 full authoring save/reopen' 'Raven VN Studio VNS5-09 full authoring round-trip smoke passed' --script res://tests/raven/vn_studio_full_authoring_e2e_smoke.gd --quit-after 240
run_check 'VN Studio VNS5-06C no-apply promotion review' 'Raven VN Studio VNS5-06C promotion remap and no-apply review smoke passed' --script res://tests/raven/vn_studio_promotion_review_smoke.gd --quit-after 240
run_check 'VN Studio VNS5-06D1 four-registry candidate' 'Raven VN Studio VNS5-06D1 four-registry no-apply package smoke passed' --script res://tests/raven/vn_studio_four_registry_promotion_smoke.gd --quit-after 240
for script in core/save_storage.gd raven/raven_ids.gd raven/raven_snapshot.gd raven/raven_reducer.gd raven/raven_campaign_store.gd raven/manor_navigation_graph.gd raven/manor_greybox.gd raven/prototype_launcher.gd raven/foundation_lab.gd raven/raven_match3_game.gd raven/raven_match3_session.gd raven/raven_match3_booster_ui.gd raven/raven_optional_campaign_controller.gd shared/upds/match3_game.gd shared/upds/dialogue_paging.gd shared/upds/player_preferences.gd shared/upds/seeded_random.gd ui/css_motion.gd match3/match3_board_shape.gd match3/match3_tile_motion_layer.gd match3/match3_tutorials.gd match3/match3_drag_model.gd match3/match3_mobile_layout.gd match3/match3_frame_visuals.gd match3/match3_board_presenter.gd match3/match3_screen_shell.gd raven/raven_match3_theme.gd raven/raven_menu_copy.gd raven/raven_settings_dialog.gd raven/raven_onboarding_dialog.gd raven/raven_audio_layer.gd raven/raven_audio_runtime.gd raven/upds_match3_campaign_adapter.gd raven/raven_vn_player.gd raven/raven_vn_catalog_adapter.gd raven/raven_vn_game_view.gd raven/raven_vn_runtime_dispatch.gd raven/raven_production_localization.gd raven/hall_tea_vn.gd raven/raven_slice_director.gd raven/vertical_slice.gd raven/content_preview.gd raven/season1_map_greybox.gd raven/manor_navigation_source.gd raven/manor_gameplay_integration_harness.gd; do
	run_check "Parse $script" '' --check-only --script "res://scripts/$script"
done
run_check 'Raven foundation smoke' 'Raven Manor foundation smoke passed' --script res://tests/raven/raven_foundation_smoke.gd --quit-after 120
run_check 'CODE-07-02 restoration restore/snapshot' 'Raven Manor restoration restore/snapshot characterization smoke passed' --script res://tests/raven/restoration_restore_smoke.gd --quit-after 120
run_check 'VNS5-06D2A save & rollback rehearsal' 'Raven VN VNS5-06D2A save and rollback projection smoke passed' --script res://tests/raven/vn_release_save_rehearsal_smoke.gd --quit-after 240
run_check 'VNS5-06D2C canonical-only runtime VN dispatch' 'Raven VN VNS5-06D2C approved-only runtime dispatch/save/locale/art smoke passed' --script res://tests/raven/vn_production_runtime_dispatch_smoke.gd --quit-after 240
# Trace this one registration so Actions logs prove the actual Godot invocation.
set -x
run_check 'GAME-QA-03 Chapter II-III production gate' 'GAME-QA-03 Chapter II-III source contract and SYNTHETIC Hall Tea smoke PASS; production Chapter II-III acceptance NOT claimed' --script res://tests/raven/vn_chapters_ii_iii_production_gate_smoke.gd --quit-after 240
set +x
run_check 'Raven navigation graph smoke' 'Raven Manor authored navigation graph smoke passed' --script res://tests/raven/manor_navigation_graph_smoke.gd --quit-after 120
run_check 'MAP-QA-02 Onoe movement adapter' 'Raven MAP-QA-02 Onoe animated segment movement smoke passed' --script res://tests/raven/onoe_segment_movement_smoke.gd --quit-after 120
run_check 'GFX-07-01 Evelyn atlas reproducibility' 'PASS: retained source reproduces baked atlas pixels and hashes' --script res://assets/raven/chibi/evelyn/g1_candidate/repair_v1/bake_atlas.gd --quit-after 300 -- --check
run_check 'GFX-07-01 Evelyn preview' 'GFX-07-01 Evelyn preview PASS' --script res://assets/raven/chibi/evelyn/g1_candidate/repair_v1/preview_smoke.gd --quit-after 240
run_check 'GFX-07-01 Evelyn gameplay host' 'GFX-07-01 Evelyn gameplay-host integration smoke passed' --script res://tests/raven/gfx_07_01_evelyn_gameplay_host_smoke.gd --quit-after 300
run_check 'MAP-QA-01 Hall source geometry' 'MAP-QA-01 Hall pilot Godot JSON/image smoke passed' --script res://tests/raven/map_qa_01_hall_smoke.gd --quit-after 120
run_check 'MAP-QA-03 Hall movement pilot' 'Raven MAP-QA-03 Hall movement pilot smoke passed' --script res://tests/raven/map_qa_03_hall_movement_smoke.gd --quit-after 120
run_check 'MAP-QA-06 authored room transitions' 'Raven MAP-QA-06 authored room transition smoke passed' --script res://tests/raven/map_qa_06_room_transitions_smoke.gd --quit-after 150
run_check 'MAP-QA-07A multi-room host' 'Raven MAP-QA-07A multi-room playable foundation smoke passed' --script res://tests/raven/map_qa_07a_multi_room_smoke.gd --quit-after 180
run_check 'MAP-QA-07B integrated first-floor draft' 'Raven MAP-QA-07B integrated first-floor authored Onoe movement smoke passed' --script res://tests/raven/map_qa_07b_integrated_first_floor_smoke.gd --quit-after 240
# MAP-EDIT-01 runs independently from the existing import smoke, also executed by pages.yml.
run_check 'MAP-EDIT-01 native route editor' 'MAP-EDIT-01 native Room Builder route document smoke passed' --script res://tests/raven/map_edit_01_routes_smoke.gd --quit-after 120
run_check 'MAP-EDIT-02 playable route preview' 'MAP-EDIT-02 saved/exported playable Onoe preview smoke passed' --script res://tests/raven/map_edit_02_playable_preview_smoke.gd --quit-after 180
run_check 'MAP-EDIT-03 native editor usability' 'MAP-EDIT-03 native editor room ownership and authoring workflow smoke passed' --script res://tests/raven/map_edit_03_usability_smoke.gd --quit-after 240
run_check 'MAP-EDIT-03A UI and navigable zones' 'MAP-EDIT-03A layout and editable draft walkable/no-go zone smoke passed' --script res://tests/raven/map_edit_03a_ui_zones_smoke.gd --quit-after 240
run_check 'MAP-EDIT-04 freehand authored routes' 'MAP-EDIT-04 freehand routes and MAP-QA-07B integration smoke passed' --script res://tests/raven/map_edit_04_freehand_routes_smoke.gd --quit-after 240
run_check 'MAP-EDIT-04A edit default NO-GO polygons' 'MAP-EDIT-04A original NO-GO polygon editing and runtime draft compatibility passed' --script res://tests/raven/map_edit_04a_default_nogo_polygons_smoke.gd --quit-after 240
run_check 'MAP-EDIT-05 fully editable constraints' 'MAP-EDIT-05 editable AI navigation constraints and integrated runtime passed' --script res://tests/raven/map_edit_05_editable_constraints_smoke.gd --quit-after 240
run_check 'MAP-QA-05 AI-authored first-floor draft' 'MAP-QA-05 first floor draft geometry smoke passed' --script res://tests/raven/map_qa_05_first_floor_draft_smoke.gd --quit-after 120
run_check 'MAP-QA-08A story POI targets' 'MAP-QA-08A narrative POI targets and unresolved-geometry contract passed' --script res://tests/raven/map_qa_08a_story_targets_smoke.gd --quit-after 120
run_check 'MAP-QA-08B visual candidate' 'MAP-QA-08B visual candidate geometry and physical movement passed' --script res://tests/raven/map_qa_08b_visual_candidate_smoke.gd --quit-after 240
run_check 'MAP-GAME-01A navigation source adapter' 'MAP-GAME-01A navigation source adapter smoke passed' --script res://tests/raven/map_game_01a_navigation_source_smoke.gd --quit-after 300
run_check 'MAP-QA-09 door evidence' 'MAP-QA-09 physical door evidence and fail-closed room approaches passed' --script res://tests/raven/map_qa_09_door_review_smoke.gd --quit-after 240
run_check 'MAP-QA-09B opening blueprint' 'MAP-QA-09B editable opening blueprint and zero-jump threshold crossings passed' --script res://tests/raven/map_qa_09b_opening_blueprint_smoke.gd --quit-after 300
run_check 'CODE-05-02/09D HC-CB architectural smoke' 'CODE-05-02/09D architectural review, paired technical travel, gates and fail-closed routes passed' --script res://tests/raven/map_qa_09d_hc_cb_architectural_smoke.gd --quit-after 300
run_check 'VN portrait rig' 'Raven VN portrait rig smoke passed' --script res://tests/raven/vn_portrait_rig_smoke.gd --quit-after 600
run_check 'VN living portraits' 'Raven VN living portraits smoke passed' --script res://tests/raven/vn_living_portraits_smoke.gd --quit-after 600
run_check 'VN persisted read-only Skip' 'Raven VN persisted read-only Skip smoke passed' --script res://tests/raven/vn_read_skip_smoke.gd --quit-after 600
run_check 'VN tri-locale save/reload parity' 'Raven tri-locale VN save/reload parity smoke passed' --script res://tests/raven/vn_locale_save_parity_smoke.gd --quit-after 240
run_check 'UPDS VN shell layout and input' 'Raven UPDS VN shell layout and input smoke passed' --script res://tests/raven/vn_shell_layout_smoke.gd --quit-after 600
run_check 'VN game frame safe-area and locale overflow' 'Raven VN game frame safe-area and locale overflow smoke passed' --script res://tests/raven/vn_shell_safe_area_smoke.gd --quit-after 240
run_check 'Runtime settings persistence and modal' 'Raven runtime settings persistence, modal and locale smoke passed' --script res://tests/raven/runtime_settings_smoke.gd --quit-after 240
run_check 'Replayable onboarding' 'Raven first-session and replayable onboarding smoke passed' --script res://tests/raven/onboarding_smoke.gd --quit-after 240
run_check 'Soundscape and audio runtime' 'Raven soundscape, audio runtime, preference gating and focus smoke passed' --script res://tests/raven/audio_runtime_smoke.gd --quit-after 1200
run_check 'Session lifecycle E2E smoke' 'Raven Manor session lifecycle E2E smoke passed' --script res://tests/raven/session_lifecycle_e2e_smoke.gd --quit-after 240
run_check 'GAME-LOOP-01 runtime reward/restoration characterization' 'Raven Manor game loop characterization smoke passed' --script res://tests/raven/game_loop_characterization_smoke.gd --quit-after 240
run_check 'GAME-LOOP-01A hotspot → gameplay QA' 'Raven GAME-LOOP-01A hotspot-to-gameplay bridge smoke passed' --script res://tests/raven/game_loop_01a_hotspot_bridge_smoke.gd --quit-after 240
run_check 'GAME-LOOP-01 G2 isolated host, persistence and Continue' 'GAME-LOOP-01 G2 isolated host/Continue/door/story/recovery smoke passed' --script res://tests/raven/game_loop_g2_host_smoke.gd --quit-after 360
run_check 'Match-3 transaction/session boundary' 'Raven Match-3 session persistence and booster transaction smoke passed' --script res://tests/raven/match3_session_smoke.gd --quit-after 180
run_check 'Match-3 independent booster UI' 'Raven Match-3 booster UI labels, gates and callbacks smoke passed' --script res://tests/raven/match3_booster_ui_smoke.gd --quit-after 120
run_check 'Match-3 checkpoint smoke' 'Raven Manor Match-3 replay checkpoint smoke passed' --script res://tests/raven/match3_checkpoint_smoke.gd --quit-after 120
run_check 'VN line checkpoint smoke' 'Raven Manor VN line checkpoint smoke passed' --script res://tests/raven/vn_cursor_smoke.gd --quit-after 120
run_check 'Licences screen' 'Raven licences screen smoke passed' --script res://tests/raven/licenses_smoke.gd --quit-after 600
run_check 'Android Back button' 'Raven Android Back button smoke passed' --script res://tests/raven/back_button_smoke.gd --quit-after 240
run_check 'Gameplay pause smoke' 'Raven Manor save-and-exit pause smoke passed' --script res://tests/raven/game_pause_smoke.gd --quit-after 120
run_check 'Main menu smoke' 'Raven Manor main menu and Prototype Lab navigation smoke passed' --script res://tests/raven/main_menu_smoke.gd --quit-after 120
run_check 'GAME-QA-02 normal menu entry boundary' 'GAME-QA-02 menu blocked-receipt fail-closed, approved real map entry and recovery smoke passed' --script res://tests/raven/game_qa_02_menu_boundary_smoke.gd --quit-after 240
run_check 'Main menu Match-3 campaign entry' 'Raven main menu Match-3 campaign entry smoke passed' --script res://tests/raven/main_menu_match3_campaign_smoke.gd --quit-after 180
run_check 'Main menu UPDS failure-mode parity' 'Raven main menu UPDS failure-mode parity smoke passed' --script res://tests/raven/main_menu_upds_parity_smoke.gd --quit-after 180
run_check 'Optional Match-3 campaign controller' 'Raven optional Match-3 campaign controller smoke passed' --script res://tests/raven/optional_campaign_controller_smoke.gd --quit-after 180
run_check 'UPDS Match-3 full-screen layout' 'Raven UPDS-style Match-3 full-screen layout smoke passed' --script res://tests/raven/match3_upds_shell_smoke.gd --quit-after 180
run_check 'Prototype Lab smoke' 'Raven Manor Prototype Lab smoke passed' --script res://tests/raven/prototype_lab_smoke.gd --quit-after 120
run_check 'UPDS engine port parity smoke' 'Raven Manor UPDS core reuse smoke passed' --script res://tests/raven/upds_core_reuse_smoke.gd --quit-after 120
run_check 'UPDS M3 visual primitives' 'Raven Manor UPDS Match-3 visual primitives smoke passed' --script res://tests/raven/upds_match3_visual_primitives_smoke.gd --quit-after 120
run_check 'Match-3 viewport pointer and modal' 'Raven Match-3 viewport pointer and modal smoke passed' --script res://tests/raven/match3_viewport_input_smoke.gd --quit-after 240
run_check 'UPDS Match3 interactive board' 'Raven Manor UPDS interactive Match-3 board smoke passed' --script res://tests/raven/upds_match3_interactive_board_smoke.gd --quit-after 120
run_check 'UPDS M3 help, blockers and retry' 'Raven Manor UPDS Match-3 help, objectives, special/blocker and retry smoke passed' --script res://tests/raven/upds_match3_presentation_states_smoke.gd --quit-after 120
run_check 'UPDS Match3 frame FX / blocker segments' 'Raven Manor UPDS special-impact and blocker-segment settle smoke passed' --script res://tests/raven/upds_match3_frame_fx_smoke.gd --quit-after 4000
run_check 'CODE-02D mobile HUD and safe-area' 'Raven Manor CODE-02D mobile HUD layout and safe-area smoke passed' --script res://tests/raven/upds_match3_mobile_hud_smoke.gd --quit-after 120
run_check 'Match3 direct QA Content Preview' 'Raven Manor Match-3 QA shortcut and UPDS Content Preview parity smoke passed.' --script res://tests/raven/content_preview_match3_qa_smoke.gd --quit-after 120
run_check 'Device matrix reachability' 'Raven Manor device matrix 320/390/430 reachability smoke passed' --script res://tests/raven/device_matrix_reachability_smoke.gd --quit-after 240
run_check 'RM-VS-01 vertical slice smoke' 'Raven Manor RM-VS-01 smoke passed' --script res://tests/raven/vertical_slice_smoke.gd --quit-after 120
run_check 'Narrative production contract smoke' 'Raven Manor production narrative contract smoke passed' --script res://tests/raven/production_narrative_smoke.gd --quit-after 120
run_check 'English translation and VN Studio parity' 'Raven English VN Studio localization smoke passed' --script res://tests/raven/vn_english_localization_smoke.gd --quit-after 240
run_check 'Belarusian translation and VN Studio parity' 'Raven Belarusian VN Studio localization smoke passed' --script res://tests/raven/vn_belarusian_localization_smoke.gd --quit-after 240
run_check 'VN background catalog / gallery' 'Raven VN background registry and 9 textures PASS' --script res://tests/raven/vn_background_gallery_smoke.gd --quit-after 120
run_check 'VN Studio responsive layout' 'Raven VN Studio responsive layout smoke passed' --editor --script res://tests/raven/vn_studio_layout_smoke.gd --quit-after 120
run_check 'VN Studio asset registry' 'Raven VN Studio asset registry read-only smoke passed' --script res://tests/raven/vn_studio_asset_registry_smoke.gd --quit-after 120
run_check 'VN Studio staged image import safety' 'Raven VN Studio staged image import safety smoke passed' --script res://tests/raven/vn_studio_staged_image_smoke.gd --quit-after 120
run_check 'VN Studio orientation/templates/undo' 'Raven VN Studio VNS5-04A orientation/template/undo smoke passed' --script res://tests/raven/vn_studio_stage_orientation_smoke.gd --quit-after 180
run_check 'VN Studio stage-v2 sidecar/props' 'Raven VN Studio VNS5-04B sidecar/focal/prop/z-order safety smoke passed' --script res://tests/raven/vn_studio_stage_v2_smoke.gd --quit-after 240
run_check 'VN Studio micro-FX timeline' 'Raven VN Studio VNS5-05A micro-FX timeline safety smoke passed' --script res://tests/raven/vn_studio_stage_fx_smoke.gd --quit-after 240
run_check 'VN Studio line-bound FX' 'Raven VN Studio VNS5-05B line-bound FX authoring smoke passed' --script res://tests/raven/vn_studio_line_fx_smoke.gd --quit-after 240
run_check 'VN reviewed-only runtime FX' 'Raven VN VNS5-05B reviewed-only runtime FX presentation smoke passed' --script res://tests/raven/vn_fx_runtime_smoke.gd --quit-after 240
run_check 'VN Studio background-state preview' 'Raven VN Studio background-state preview smoke passed' --script res://tests/raven/vn_studio_backgrounds_smoke.gd --quit-after 120
run_check 'Approved character art integration' 'Raven approved character art smoke passed' --script res://tests/raven/vn_character_art_smoke.gd --quit-after 240
run_check 'Layered Hall VN pilot smoke' 'Raven Manor Hall tea VN pilot smoke passed' --script res://tests/raven/hall_tea_vn_smoke.gd --quit-after 120
run_check 'Live Raven VN gameplay backgrounds' 'Raven live VN background compositor passed' --script res://tests/raven/vn_runtime_background_smoke.gd --quit-after 240
run_check 'Hall VN runtime UI smoke' 'Raven Manor Hall VN UI runtime smoke passed' --script res://tests/raven/hall_tea_vn_ui_smoke.gd --quit-after 240
run_check 'Whole season1 map smoke' 'Raven Manor continuous season1 map smoke passed' --script res://tests/raven/season1_map_smoke.gd --quit-after 120
run_check 'Campaign Season 1 executability audit' 'Raven Manor campaign Season 1 audit passed' --script res://tests/raven/campaign_season1_audit_smoke.gd --quit-after 240

run_check 'GAME-LOOP-02 player map' 'GAME-LOOP-02 player map entry and production gate refresh smoke passed' --script res://tests/raven/game_loop_02_player_map_smoke.gd --quit-after 300

run_check 'MAP-PROD-01 candidate' 'MAP-PROD-01 candidate: Evelyn, 4 HC/CB directions, gates, relock, cancel, NO-GO and 65-degree art validation PASS' --script res://tests/raven/map_prod_01_hc_cb_candidate_smoke.gd --quit-after 300

run_check 'G2 production integration' 'G2 production-contract integrated map, Evelyn, traversal, VN/Match-3, save/recovery and RU/BE/EN PASS' --script res://tests/raven/game_loop_g2_production_integration_smoke.gd --quit-after 1000
run_check 'Chapter I map flow' 'Chapter I map flow, Continue on every step and ending smoke passed' --script res://tests/raven/chapter_one_map_flow_smoke.gd --quit-after 1000
run_check 'Chapter II map flow' 'Chapter II map flow, Continue on every step and ending smoke passed' --script res://tests/raven/chapter_two_map_flow_smoke.gd --quit-after 1000
run_check 'Chapter III map flow' 'Chapter III map flow, Continue on every step and ending smoke passed' --script res://tests/raven/chapter_three_map_flow_smoke.gd --quit-after 1000
run_check 'Chapter IV map flow' 'Chapter IV map flow, Continue on every step and ending smoke passed' --script res://tests/raven/chapter_four_map_flow_smoke.gd --quit-after 1000
run_check 'Chapter V map flow' 'Chapter V map flow, Continue on every step and ending smoke passed' --script res://tests/raven/chapter_five_map_flow_smoke.gd --quit-after 1000
run_check 'Chapter VI map flow' 'Chapter VI map flow, Continue on every step and season ending smoke passed' --script res://tests/raven/chapter_six_map_flow_smoke.gd --quit-after 1000
run_check 'Living manor map' 'Raven living manor map smoke passed' --script res://tests/raven/map_live_01_smoke.gd --quit-after 2000
run_check 'Eight ball and tarot' 'Raven fortune smoke passed' --script res://tests/raven/fortune_smoke.gd --quit-after 2000
run_check 'Free walking' 'Raven free walking smoke passed' --script res://tests/raven/free_walk_smoke.gd --quit-after 40000
run_check 'Even walking pace' 'Raven even walking pace smoke passed' --script res://tests/raven/walk_pace_smoke.gd --quit-after 2500
run_check 'Match-3 phone board and motion' 'Raven Match-3 phone board, tile motion and celebration smoke passed' --script res://tests/raven/match3_juice_smoke.gd --quit-after 4000
run_check 'Match-3 start card' 'Raven Match-3 start card smoke passed' --script res://tests/raven/match3_start_card_smoke.gd --quit-after 4000
run_check 'Match-3 busy board' 'Raven Match-3 busy board smoke passed' --script res://tests/raven/match3_busy_board_smoke.gd --quit-after 8000
run_check 'VN scene titles fit' 'Raven VN scene titles fit smoke passed' --script res://tests/raven/vn_title_fit_smoke.gd --quit-after 2000
run_check 'Player screens without stubs' 'Raven player screens without developer stubs smoke passed' --script res://tests/raven/player_screens_no_stubs_smoke.gd --quit-after 4000
