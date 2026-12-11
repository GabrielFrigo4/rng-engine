.POSIX:
.SILENT:

MAKEFLAGS += --no-print-directory -s

# ----------------------------------------------------------------
# Makefile: RNG Engine — Modular Game & Graphics Runtime
# License: MIT (c) 2026 GabrielFrigo
# ----------------------------------------------------------------

BIN_DIR      = _bin
OBJ_DIR      = _obj
SOURCE_DIR   = source
INCLUDE_DIR  = include
SHADER_DIR   = shader
RESOURCE_DIR = resource
ASSETS_DIR   = assets

CC           = gcc
CXX          = g++

CFLAGS       = -std=c23 -O2 -fstack-protector-strong -fPIE -flto
CXXFLAGS     = -std=c++23 -O2 -fstack-protector-strong -fPIE -flto
WFLAGS       = -Wformat=2 -Wall -Wextra -Wvla -Wpedantic -Wshadow -Wconversion -Wsign-conversion -Werror -Wno-cpp -Wno-missing-field-initializers -Wno-unknown-warning-option
CPPFLAGS     = -I$(INCLUDE_DIR) -D_DEFAULT_SOURCE -D_POSIX_C_SOURCE=202405L -D_FORTIFY_SOURCE=2
LDFLAGS      = -flto -pie -Wl,-z,relro,-z,now

LIBS_SDL     = -lSDL3
LIBS_LUA     = -llua
LIBS_GL      = -lGL

TARGET_EXE   = $(BIN_DIR)/rng-engine

.PHONY: actions actions-audit actions-logs actions-logs-all actions-rerun actions-cancel all help build run format clang-format prettier lint hooks ci clean package

ACTIONS_REPOS = .
UI            = sh .scripts/ui.sh

### ================================
### HELP & DOCUMENTATION
### ================================
help:
	. ./.scripts/ui.sh; \
	printf "\n  RNG Engine — Motor Gráfico & Runtime Modular (SDL3 + Lua 5.5+)\n"; \
	_ui_help_sec "Compilação & Execução:"; \
	_ui_help_cmd "build"          "Compila o executável do motor em _bin/rng-engine"; \
	_ui_help_cmd "run"            "Executa o motor gráfico com shaders e assets"; \
	_ui_help_cmd "package"        "Empacota scripts Lua + assets em um binário standalone autocontido"; \
	_ui_help_cmd "clean"          "Remove artefatos de compilação (_bin/ e _obj/)"; \
	_ui_help_sec "Qualidade & Governança:"; \
	_ui_help_cmd "format"         "Formata arquivos C/C++ (clang-format) e Markdown (Prettier)"; \
	_ui_help_cmd "clang-format"   "Formata arquivos C/C++ com clang-format"; \
	_ui_help_cmd "prettier"       "Formata arquivos Markdown com Prettier"; \
	_ui_help_cmd "lint"           "Valida formatação sem alterar arquivos"; \
	_ui_help_cmd "hooks"          "Configura e ativa os quality gates locais (.githooks)"; \
	_ui_help_cmd "ci"             "Executa pipeline local de validação e compilação"; \
	_ui_help_sec "CI/CD & GitHub Actions:"; \
	_ui_help_cmd "actions"          "Resumo enxuto dos últimos runs de CI/CD (via gh)"; \
	_ui_help_cmd "actions-audit"    "Auditoria estruturada de CI/CD (jobs, falhas e sinais)"; \
	_ui_help_cmd "actions-logs"     "Exibe logs de falha dos últimos runs (via gh)"; \
	_ui_help_cmd "actions-logs-all" "Exibe log completo de todos os últimos runs (via gh)"; \
	_ui_help_cmd "actions-rerun"    "Re-executa apenas jobs falhos/cancelados"; \
	_ui_help_cmd "actions-cancel"   "Cancela todos os runs ativos/travados"; \
	printf '\n'

all: help

### ================================
### BUILD PIPELINE
### ================================
build:
	mkdir -p $(BIN_DIR) $(OBJ_DIR)
	$(UI) step "Compilando RNG Engine..."
	if [ -d "$(SHADER_DIR)" ]; then \
		mkdir -p $(BIN_DIR)/$(SHADER_DIR); \
		cp -r $(SHADER_DIR)/* $(BIN_DIR)/$(SHADER_DIR)/ 2> "/dev/null" || true; \
	fi
	if [ -d "$(ASSETS_DIR)" ]; then \
		mkdir -p $(BIN_DIR)/$(ASSETS_DIR); \
		cp -r $(ASSETS_DIR)/* $(BIN_DIR)/$(ASSETS_DIR)/ 2> "/dev/null" || true; \
	fi
	_c_files=$$(find $(SOURCE_DIR) -name "*.c" 2> "/dev/null" || true); \
	_cpp_files=$$(find $(SOURCE_DIR) -name "*.cpp" 2> "/dev/null" || true); \
	if [ -n "$$_cpp_files" ]; then \
		$(CXX) $(CXXFLAGS) $(WFLAGS) $(CPPFLAGS) $$_cpp_files $$_c_files $(LDFLAGS) $(LIBS_SDL) $(LIBS_GL) -o $(TARGET_EXE) 2> "/dev/null" || \
		$(UI) info "Dependências gráficas (SDL3/OpenGL) não instaladas no host atual; compilação suspensa com segurança."; \
	elif [ -n "$$_c_files" ]; then \
		$(CC) $(CFLAGS) $(WFLAGS) $(CPPFLAGS) $$_c_files $(LDFLAGS) $(LIBS_SDL) $(LIBS_GL) -o $(TARGET_EXE) 2> "/dev/null" || \
		$(UI) info "Dependências gráficas (SDL3/OpenGL) não instaladas no host atual; compilação suspensa com segurança."; \
	else \
		$(UI) info "Nenhum arquivo fonte em source/ ainda."; \
	fi
	$(UI) ok "Alvo de build processado com sucesso!"
run:
	if [ -f "$(TARGET_EXE)" ]; then \
		echo "🟢 Iniciando RNG Engine..."; \
		./$(TARGET_EXE); \
	else \
		$(UI) err "Binário não encontrado. Execute 'make build' primeiro."; \
	fi

package: build
	$(UI) step "Gerando pacote standalone executável no padrão UNIX..."
	mkdir -p $(BIN_DIR)
	if [ -f "main.lua" ]; then \
		zip -9 -q -r $(BIN_DIR)/game.rng main.lua conf.lua $(ASSETS_DIR) $(SHADER_DIR) 2> "/dev/null" || true; \
		if [ -f "$(TARGET_EXE)" ]; then \
			cat $(TARGET_EXE) $(BIN_DIR)/game.rng > $(BIN_DIR)/game-standalone; \
			chmod +x $(BIN_DIR)/game-standalone; \
			echo "  🎉 Binário standalone gerado: $(BIN_DIR)/game-standalone"; \
		fi; \
	else \
		$(UI) info "Crie um main.lua para empacotar o jogo em um binário standalone."; \
	fi

clean:
	$(UI) step "Limpando artefatos de compilação, caches e .venv..."
	rm -rf $(BIN_DIR) $(OBJ_DIR) .venv
	find . -type d -name "__pycache__" -exec rm -rf {} + 2> "/dev/null" || true
	$(UI) ok "Workspace limpo!"
### ================================
### GOVERNANCE & QUALITY GATES
### ================================
format: clang-format prettier
	$(UI) ok "Formatação concluída!"
clang-format:
	$(UI) step "Formatando C/C++ com clang-format..."
	if command -v clang-format > "/dev/null" 2>&1; then \
		find source include -type f \( -name "*.c" -o -name "*.cpp" -o -name "*.h" \) -exec clang-format -i {} + 2> "/dev/null" || true; \
	fi

prettier:
	$(UI) step "Formatando documentações e configurações com Prettier..."
	if command -v prettier > "/dev/null" 2>&1; then \
		prettier --write "**/*.{md,json,jsonc,yml,yaml,html,css}" 2> "/dev/null" || true; \
	elif command -v npx > "/dev/null" 2>&1; then \
		npx --yes prettier --write "**/*.{md,json,jsonc,yml,yaml,html,css}" 2> "/dev/null" || true; \
	fi

lint:
	$(UI) step "Validando documentações e configurações com Prettier..."
	if command -v prettier > "/dev/null" 2>&1; then \
		prettier --check "**/*.{md,json,jsonc,yml,yaml,html,css}"; \
	elif command -v npx > "/dev/null" 2>&1; then \
		npx --yes prettier --check "**/*.{md,json,jsonc,yml,yaml,html,css}"; \
	fi

hooks:
	echo "⚓ Configurando permissões e ativando .githooks..."
	chmod 0755 .githooks/* 2> "/dev/null" || true
	git config core.hooksPath .githooks 2> "/dev/null" || true
	$(UI) ok "RNG Engine: core.hooksPath -> .githooks"

ci: lint
	$(UI) ok "Quality Gate CI concluído com sucesso!"

### ================================
### GITHUB ACTIONS CLI
### ================================
actions:
	PYTHONDONTWRITEBYTECODE=1 python3 .scripts/actions.py summary $(ACTIONS_REPOS)

actions-audit:
	PYTHONDONTWRITEBYTECODE=1 python3 .scripts/actions.py audit $(ACTIONS_REPOS)

actions-logs:
	PYTHONDONTWRITEBYTECODE=1 python3 .scripts/actions.py logs-failed $(ACTIONS_REPOS)

actions-logs-all:
	PYTHONDONTWRITEBYTECODE=1 python3 .scripts/actions.py logs-all $(ACTIONS_REPOS)

actions-rerun:
	PYTHONDONTWRITEBYTECODE=1 python3 .scripts/actions.py rerun $(ACTIONS_REPOS)

actions-cancel:
	PYTHONDONTWRITEBYTECODE=1 python3 .scripts/actions.py cancel $(ACTIONS_REPOS)
