#!/bin/bash
# Local AI Control Center - Ultra Low VRAM (Colorized & High-Detail Diagnostics)

# Color variables
GREEN='\033[1;32m'
YELLOW='\033[1;33m'
BLUE='\033[1;34m'
RED='\033[1;31m'
NC='\033[0m' # No Color

# Environment Variables & Paths
AI_ENV_DIR="$HOME/ai-env"
OLLAMA_LOG_DIR="$HOME/.ollama"
OLLAMA_LOG="$OLLAMA_LOG_DIR/ollama.log"
WEBUI_LOG="$OLLAMA_LOG_DIR/webui.log"

# AMD iGPU & Vulkan Optimizations
export OLLAMA_VULKAN=1
export OLLAMA_IGPU_ENABLE=1
export GGML_VK_VISIBLE_DEVICES=0
export HSA_OVERRIDE_GFX_VERSION=9.0.0

# VRAM-saving tweaks
export OLLAMA_NUM_PARALLEL=1       
export OLLAMA_FLASH_ATTENTION=1    

# Open WebUI RAM-saving tweaks
export ENABLE_RAG=False            
export ENABLE_DIGITAL_MANIFOLD=False
export WEBUI_AUTH=False            

# Ensure log directory exists
mkdir -p "$OLLAMA_LOG_DIR"

start_services() {
    echo -e "${BLUE}====================================================${NC}"
    echo -e "${BLUE}            STARTING LOCAL AI ENVIRONMENT           ${NC}"
    echo -e "${BLUE}====================================================${NC}"

    # Ensure systemd service is not active/blocking ports
    if systemctl is-active --quiet ollama; then
        echo -e "${YELLOW}[i] Stopping systemd Ollama conflict...${NC}"
        sudo systemctl stop ollama
    fi

    # 1. Start Ollama in User Space
    if pgrep -x "ollama" > /dev/null; then
        echo -e "${GREEN}[✓] Ollama is already running.${NC}"
    else
        echo -e "${YELLOW}[i] Launching Ollama on AMD Radeon iGPU...${NC}"
        ollama serve > "$OLLAMA_LOG" 2>&1 &
        
        # Port checking loop
        until curl -s http://127.0.0.1:11434/api/tags > /dev/null; do
            sleep 0.5
        done
        echo -e "${GREEN}[✓] Ollama engine ready.${NC}"
    fi

    # 2. Start Open WebUI inside the Sandbox Virtual Env
    if pgrep -f "open-webui serve" > /dev/null; then
        echo -e "${GREEN}[✓] Open WebUI is already running.${NC}"
    else
        echo -e "${YELLOW}[i] Launching Open WebUI (RAM Optimized)...${NC}"
        source "$AI_ENV_DIR/bin/activate"
        open-webui serve > "$WEBUI_LOG" 2>&1 &
        
        # Web UI interface checking loop
        until curl -s http://127.0.0.1:8080 > /dev/null; do
            sleep 0.5
        done
        echo -e "${GREEN}[✓] Open WebUI engine ready.${NC}"
    fi

    echo -e "${BLUE}----------------------------------------------------${NC}"
    echo -e " ${GREEN}Local AI is up! Open:${NC} http://localhost:8080"
    echo -e "${BLUE}----------------------------------------------------${NC}"
}

stop_services() {
    echo -e "${RED}====================================================${NC}"
    echo -e "${RED}     PURGING SERVICES & FREEING VRAM / RAM          ${NC}"
    echo -e "${RED}====================================================${NC}"

    # 1. Stop Open WebUI
    echo -e "${YELLOW}[i] Stopping Open WebUI webserver...${NC}"
    pkill -15 -f "open-webui serve" || true
    sleep 1
    pkill -9 -f "open-webui serve" || true
    pkill -9 -f "uvicorn" || true

    # 2. Stop Ollama & Model Runners
    echo -e "${YELLOW}[i] Stopping Ollama & flushing VRAM models...${NC}"
    pkill -15 -x "ollama" || true
    sleep 1
    pkill -9 -x "ollama" || true
    pkill -9 -f "ollama runner" || true

    # 3. Clean up virtual environment processes
    pkill -9 -f "ai-env" || true

    # 4. Flush Linux memory pages (if running as root/sudo)
    if [ "$EUID" -eq 0 ]; then
        echo -e "${YELLOW}[i] Flushing system Cache Tables...${NC}"
        sync && echo 3 > /proc/sys/vm/drop_caches
    else
        echo -e "${YELLOW}[i] Run with 'sudo ai stop' if you want to flush OS cache tables.${NC}"
    fi

    echo -e "${GREEN}[✓] All AI services terminated. VRAM and System RAM cleared!${NC}"
    echo -e "${RED}====================================================${NC}"
}

status_services() {
    echo -e "${BLUE}====================================================${NC}"
    echo -e "${BLUE}             LOCAL AI DIAGNOSTICS                  ${NC}"
    echo -e "${BLUE}====================================================${NC}"

    if pgrep -x "ollama" > /dev/null; then
        echo -e "Ollama (GPU Engine):      ${GREEN}RUNNING${NC}"
    else
        echo -e "Ollama (GPU Engine):      ${RED}STOPPED${NC}"
    fi

    if pgrep -f "open-webui serve" > /dev/null; then
        echo -e "Open WebUI (Web Host):    ${GREEN}RUNNING (http://localhost:8080)${NC}"
    else
        echo -e "Open WebUI (Web Host):    ${RED}STOPPED${NC}"
    fi

    echo -e "${BLUE}----------------------------------------------------${NC}"
    echo -e "${BLUE}                 ACTIVE GPU MODELS                  ${NC}"
    echo -e "${BLUE}----------------------------------------------------${NC}"
    if pgrep -x "ollama" > /dev/null; then
        # Print basic running status
        ollama ps
        
        # Pull exact model layer details from Ollama local API endpoint to show GPU split
        echo -e "${BLUE}----------------------------------------------------${NC}"
        echo -e "${BLUE}             VRAM LAYER DISTRIBUTION                ${NC}"
        echo -e "${BLUE}----------------------------------------------------${NC}"
        
        # Query local Ollama API
        API_RESPONSE=$(curl -s http://127.0.0.1:11434/api/ps)
        
        # Parse running models if any exist
        if [[ -n "$API_RESPONSE" && "$API_RESPONSE" != '{"models":[]}' ]]; then
            # Format and display the breakdown
            echo "$API_RESPONSE" | grep -o '"name":"[^"]*"' | sed 's/"name":"//;s/"//' | while read -r model_name; do
                echo -e "Model Name: ${GREEN}$model_name${NC}"
                
                # Retrieve runtime log output to inspect the exact loaded layer split
                # This scans the tail of the log for the most recent layer assignments
                if [ -f "$OLLAMA_LOG" ]; then
                    LAYERS_INFO=$(grep -E "Vulkan|dynamic_fallback|layer" "$OLLAMA_LOG" | tail -n 15 || true)
                    if [[ -n "$LAYERS_INFO" ]]; then
                        echo -e "${YELLOW}[i] Memory offloading detail:${NC}"
                        echo "$LAYERS_INFO" | grep -E "split|layer|vram|system|Vulkan" || echo "Processing entirely on Vulkan GPU."
                    fi
                fi
            done
        else
            echo "No models are currently held active in memory."
        fi
    else
        echo -e "${RED}Ollama offline. No models loaded into VRAM.${NC}"
    fi
    echo -e "${BLUE}====================================================${NC}"
}

case "${1:-}" in
    start)
        start_services
        ;;
    stop)
        stop_services
        ;;
    restart)
        stop_services
        sleep 1
        start_services
        ;;
    status)
        status_services
        ;;
    *)
        echo "Usage: ai {start|stop|restart|status}"
        exit 1
        ;;
esac