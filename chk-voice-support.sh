#!/bin/bash

# Script to check for OpenAI Whisper prerequisites on a Linux machine (Ubuntu/Debian-like)

clear
echo "--- Checking OpenAI Whisper Prerequisites ---"

REQUIRED_COMMANDS=("ffmpeg" "python3" "pip")
ALL_PREREQS_MET=true

# 1. Check for required system commands (ffmpeg, python3, pip)
for cmd in "${REQUIRED_COMMANDS[@]}"; do
    if command -v "$cmd" &> /dev/null; then
        echo "✅ Found $cmd"
    else
        echo "❌ MISSING: $cmd. You may need to install it. For Debian/Ubuntu, try: sudo apt install $cmd"
        ALL_PREREQS_MET=false
    fi
done

# 2. Check Python version
if command -v python3 &> /dev/null; then
    # Get the major.minor version (e.g., 3.10)
    PYTHON_VERSION=$(python3 -c "import sys; print(f'{sys.version_info.major}.{sys.version_info.minor}')")
    PYTHON_MAJOR=$(echo "$PYTHON_VERSION" | cut -d'.' -f1)
    PYTHON_MINOR=$(echo "$PYTHON_VERSION" | cut -d'.' -f2)

    if [ "$PYTHON_MAJOR" -eq 3 ] && [ "$PYTHON_MINOR" -ge 8 ] && [ "$PYTHON_MINOR" -le 11 ]; then
        echo "✅ Python version $PYTHON_VERSION is compatible (3.8 - 3.11 recommended)."
    elif [ "$PYTHON_MAJOR" -eq 3 ] && [ "$PYTHON_MINOR" -ge 7 ]; then
        echo "⚠️ Python version $PYTHON_VERSION is installed. Whisper is compatible with 3.7+, but 3.8-3.11 is generally recommended."
    else
        echo "❌ WARNING: Python version $PYTHON_VERSION might be too old or not a recognized major version. 3.8 - 3.11 is recommended."
        # Don't set ALL_PREREQS_MET to false for older 3.x versions, as it might still work.
    fi
fi

# 3. Check for python3-venv module (highly recommended for isolation)
if command -v python3 &> /dev/null; then
    if python3 -c "import venv" &> /dev/null; then
        echo "✅ Python 'venv' module is available (recommended for virtual environments)."
    else
        echo "❌ MISSING: Python 'venv' module. For Debian/Ubuntu, install with: sudo apt install python3-venv"
        ALL_PREREQS_MET=false
    fi
fi

# 4. Check for torch/CUDA/GPU (Optional but highly recommended for performance)
echo ""
echo "--- GPU/PyTorch Check (Optional, but recommended for speed) ---"
if command -v python3 &> /dev/null; then
    # Try to check for PyTorch and CUDA support
    TORCH_CHECK=$(python3 -c "
try:
    import torch
    print(f'PyTorch installed: {torch.__version__}')
    if torch.cuda.is_available():
        print(f'CUDA is available. Device count: {torch.cuda.device_count()}')
        for i in range(torch.cuda.device_count()):
            print(f'  - Device {i}: {torch.cuda.get_device_name(i)}')
    else:
        print('CUDA is NOT available. Whisper will run on CPU (slower).')
except ImportError:
    print('PyTorch is NOT installed.')
" 2>&1)
    
    if echo "$TORCH_CHECK" | grep -q "PyTorch installed"; then
        echo "$TORCH_CHECK"
    else
        echo "⚠️ PyTorch is NOT installed (it will be installed with 'pip install openai-whisper')."
        echo "   If you have an NVIDIA GPU, install the PyTorch version with CUDA support manually for best performance, e.g.:"
        echo "   pip install torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu121"
    fi
else
    echo "Skipping GPU/PyTorch check: python3 not found."
fi

# 5. Final Summary
echo ""
echo "--- Installation Summary ---"
if [ "$ALL_PREREQS_MET" = true ]; then
    echo "🎉 Basic prerequisites appear to be met!"
    echo "You should now create a virtual environment and install:"
    echo "python3 -m venv whisper-env"
    echo "source whisper-env/bin/activate"
    echo "pip install -U openai-whisper"
else
    echo "⚠️ Some basic prerequisites are MISSING or require action. Please review the '❌' lines above."
fi