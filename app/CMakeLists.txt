cmake_minimum_required(VERSION 3.16)
project(DiceleafAppLoad LANGUAGES CXX)
option(REDICEABLE_PAPER_PRO "Build for Paper Pro with Qt tablet input instead of RM2 raw pen coordinates" OFF)
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_AUTOMOC ON)
find_package(Qt6 REQUIRED COMPONENTS Quick Qml)
add_library(diceleafnative SHARED plugin.cpp CharacterState.cpp InkAutosave.cpp InkEdits.cpp CharacterState.h Leveling.cpp TypedNotes.cpp Catalog.cpp CharacterDeletion.cpp CreationDrafts.cpp Rest.cpp Proficiency.cpp Spellcasting.cpp Defenses.cpp)
target_link_libraries(diceleafnative PRIVATE Qt6::Quick Qt6::Qml)
if(REDICEABLE_PAPER_PRO)
    if(NOT CMAKE_SYSTEM_PROCESSOR MATCHES "aarch64|arm64")
        message(FATAL_ERROR "Paper Pro requires the ARM64 ferrari SDK")
    endif()
    target_compile_definitions(diceleafnative PRIVATE REDICEABLE_PAPER_PRO=1)
endif()
file(GLOB LEVELING_DATA RELATIVE "${CMAKE_CURRENT_SOURCE_DIR}" CONFIGURE_DEPENDS "data/leveling/*.json")
qt_add_resources(diceleafnative "diceleaf_appload_data" PREFIX "/" FILES ${LEVELING_DATA} data/catalog.json data/creation-classes.json data/feature-reference.json data/item-costs.json data/default-character.json data/warlock_leveling.json rules/diceleaf-library-import.json)
set_target_properties(diceleafnative PROPERTIES LIBRARY_OUTPUT_DIRECTORY "${CMAKE_BINARY_DIR}/native")
add_executable(diceleaf-appload-probe probe.cpp)
target_link_libraries(diceleaf-appload-probe PRIVATE Qt6::Quick Qt6::Qml)
find_package(Qt6 REQUIRED COMPONENTS Test)
add_executable(diceleaf-input-tests input-tests.cpp)
target_link_libraries(diceleaf-input-tests PRIVATE Qt6::Quick Qt6::Qml Qt6::Test)
add_executable(diceleaf-ink-benchmark ink-benchmark.cpp)
target_link_libraries(diceleaf-ink-benchmark PRIVATE Qt6::Quick Qt6::Qml)
add_executable(diceleaf-navigation-tests ui-smoke-tests.cpp)
target_link_libraries(diceleaf-navigation-tests PRIVATE Qt6::Quick Qt6::Qml Qt6::Test)
add_executable(diceleaf-character-tests character-tests.cpp)
target_link_libraries(diceleaf-character-tests PRIVATE Qt6::Quick Qt6::Qml Qt6::Test)
add_executable(diceleaf-leveling-tests leveling-tests.cpp)
target_link_libraries(diceleaf-leveling-tests PRIVATE Qt6::Quick Qt6::Qml Qt6::Test)
add_executable(diceleaf-typed-notes-tests typed-notes-tests.cpp)
target_link_libraries(diceleaf-typed-notes-tests PRIVATE Qt6::Quick Qt6::Qml Qt6::Test)

add_executable(diceleaf-catalog-tests catalog-tests.cpp)
target_link_libraries(diceleaf-catalog-tests PRIVATE Qt6::Quick Qt6::Qml Qt6::Test)

add_executable(diceleaf-deletion-tests deletion-tests.cpp)
target_link_libraries(diceleaf-deletion-tests PRIVATE Qt6::Quick Qt6::Qml Qt6::Test)

add_executable(diceleaf-spell-setup-tests spell-setup-tests.cpp)
target_link_libraries(diceleaf-spell-setup-tests PRIVATE Qt6::Quick Qt6::Qml Qt6::Test)

add_executable(diceleaf-release-tests release-tests.cpp)
target_link_libraries(diceleaf-release-tests PRIVATE Qt6::Quick Qt6::Qml Qt6::Test)

add_executable(diceleaf-rest-tests rest-tests.cpp)
target_link_libraries(diceleaf-rest-tests PRIVATE diceleafnative Qt6::Quick Qt6::Qml Qt6::Test)

add_executable(diceleaf-proficiency-tests proficiency-tests.cpp)
target_link_libraries(diceleaf-proficiency-tests PRIVATE diceleafnative Qt6::Quick Qt6::Qml Qt6::Test)

add_executable(diceleaf-spellcasting-tests spellcasting-tests.cpp)
target_link_libraries(diceleaf-spellcasting-tests PRIVATE diceleafnative Qt6::Quick Qt6::Qml Qt6::Test)

add_executable(diceleaf-defense-tests defense-tests.cpp)
target_link_libraries(diceleaf-defense-tests PRIVATE diceleafnative Qt6::Quick Qt6::Qml Qt6::Test)

add_executable(rediceable-screenshots screenshots.cpp)
target_link_libraries(rediceable-screenshots PRIVATE diceleafnative Qt6::Quick Qt6::Qml Qt6::Test)
add_executable(rediceable-typed-notes-benchmark typed-notes-benchmark.cpp)
target_link_libraries(rediceable-typed-notes-benchmark PRIVATE Qt6::Quick Qt6::Qml Qt6::Test)
add_executable(rediceable-startup-benchmark startup-benchmark.cpp)
target_link_libraries(rediceable-startup-benchmark PRIVATE Qt6::Quick Qt6::Qml Qt6::Test)
add_executable(rediceable-lazy-loading-tests lazy-loading-tests.cpp)
target_link_libraries(rediceable-lazy-loading-tests PRIVATE Qt6::Quick Qt6::Qml Qt6::Test)
if(REDICEABLE_PAPER_PRO)
    add_executable(rediceable-paperpro-input-tests paperpro-input-tests.cpp)
    target_link_libraries(rediceable-paperpro-input-tests PRIVATE Qt6::Quick Qt6::Qml Qt6::Test)
endif()

add_executable(rediceable-roll-benchmark roll-benchmark.cpp)
target_link_libraries(rediceable-roll-benchmark PRIVATE Qt6::Quick Qt6::Qml Qt6::Test)

add_executable(rediceable-roll-tests roll-tests.cpp)
target_link_libraries(rediceable-roll-tests PRIVATE diceleafnative Qt6::Quick Qt6::Qml Qt6::Test)

add_executable(rediceable-catalog-benchmark catalog-benchmark.cpp)
target_link_libraries(rediceable-catalog-benchmark PRIVATE Qt6::Quick Qt6::Qml Qt6::Test)

add_executable(rediceable-settings-tests settings-tests.cpp)
target_link_libraries(rediceable-settings-tests PRIVATE diceleafnative Qt6::Quick Qt6::Qml Qt6::Test)
add_executable(rediceable-settings-ui-tests settings-ui-tests.cpp)
target_link_libraries(rediceable-settings-ui-tests PRIVATE Qt6::Quick Qt6::Qml Qt6::Test)

add_executable(rediceable-warlock-viewport-tests warlock-viewport-tests.cpp)
target_link_libraries(rediceable-warlock-viewport-tests PRIVATE Qt6::Quick Qt6::Qml Qt6::Test)

add_executable(rediceable-creation-draft-tests creation-draft-tests.cpp)
target_link_libraries(rediceable-creation-draft-tests PRIVATE diceleafnative Qt6::Quick Qt6::Qml Qt6::Test)
add_executable(rediceable-creation-draft-ui-tests creation-draft-ui-tests.cpp)
target_link_libraries(rediceable-creation-draft-ui-tests PRIVATE Qt6::Quick Qt6::Qml Qt6::Test)

add_executable(rediceable-character-file-tests character-file-tests.cpp)
target_link_libraries(rediceable-character-file-tests PRIVATE diceleafnative Qt6::Quick Qt6::Qml)
target_compile_definitions(rediceable-character-file-tests PRIVATE REDICEABLE_IMPORT_FIXTURE="${CMAKE_CURRENT_SOURCE_DIR}/../tools/character-import/character-template.json")

add_executable(rediceable-theme-tests theme-tests.cpp)
target_link_libraries(rediceable-theme-tests PRIVATE diceleafnative Qt6::Quick Qt6::Qml Qt6::Test)
add_executable(rediceable-theme-ui-tests theme-ui-tests.cpp)
target_link_libraries(rediceable-theme-ui-tests PRIVATE Qt6::Quick Qt6::Qml Qt6::Test)

add_executable(rediceable-journal-ui-tests journal-ui-tests.cpp)
target_link_libraries(rediceable-journal-ui-tests PRIVATE Qt6::Quick Qt6::Qml Qt6::Test)

add_executable(rediceable-damage-ui-tests damage-ui-tests.cpp)
target_link_libraries(rediceable-damage-ui-tests PRIVATE Qt6::Quick Qt6::Qml Qt6::Test)

add_executable(rediceable-interaction-tests interaction-tests.cpp)
target_link_libraries(rediceable-interaction-tests PRIVATE Qt6::Quick Qt6::Qml Qt6::Test)

add_executable(rediceable-refresh-layout-tests refresh-layout-tests.cpp)
target_link_libraries(rediceable-refresh-layout-tests PRIVATE Qt6::Quick Qt6::Qml Qt6::Test)

add_executable(rediceable-controls-layout-tests controls-layout-tests.cpp)
target_link_libraries(rediceable-controls-layout-tests PRIVATE Qt6::Quick Qt6::Qml Qt6::Test)

add_executable(rediceable-swipe-surface-tests swipe-surface-tests.cpp)
target_link_libraries(rediceable-swipe-surface-tests PRIVATE Qt6::Quick Qt6::Qml Qt6::Test)

add_executable(rediceable-pagination-ui-tests pagination-ui-tests.cpp)
target_link_libraries(rediceable-pagination-ui-tests PRIVATE Qt6::Quick Qt6::Qml Qt6::Test)

add_executable(rediceable-ink-latency-tests ink-latency-tests.cpp)
target_link_libraries(rediceable-ink-latency-tests PRIVATE Qt6::Quick Qt6::Qml Qt6::Test)

add_executable(rediceable-ink-autosave-tests ink-autosave-tests.cpp)
target_link_libraries(rediceable-ink-autosave-tests PRIVATE diceleafnative Qt6::Quick Qt6::Qml Qt6::Test)
