#!/bin/bash
# ============================================
# LingBot-World Environment Setup Script
# 自动部署运行环境
# ============================================

set -e

ENV_NAME="lingbot-world"
PYTHON_VERSION="3.10"

echo "========================================"
echo "LingBot-World Environment Setup"
echo "========================================"

# 检测 conda 是否可用
if command -v conda &> /dev/null; then
    CONDA_CMD="conda"
elif [ -f "$HOME/miniconda3/bin/conda" ]; then
    CONDA_CMD="$HOME/miniconda3/bin/conda"
elif [ -f "$HOME/anaconda3/bin/conda" ]; then
    CONDA_CMD="$HOME/anaconda3/bin/conda"
else
    echo "[WARNING] Conda not found. Using pip directly."
    CONDA_CMD=""
fi

# 获取脚本所在目录
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

if [ -n "$CONDA_CMD" ]; then
    echo "[INFO] Using conda: $CONDA_CMD"

    # 初始化 conda
    eval "$($CONDA_CMD shell.bash hook)"

    # 检查环境是否存在
    if conda env list | grep -q "^${ENV_NAME} "; then
        echo "[INFO] Environment '${ENV_NAME}' already exists. Activating..."
    else
        echo "[INFO] Creating conda environment: ${ENV_NAME} (Python ${PYTHON_VERSION})"
        conda create -n "${ENV_NAME}" python="${PYTHON_VERSION}" -y
    fi

    # 激活环境
    conda activate "${ENV_NAME}"
    echo "[INFO] Activated environment: ${ENV_NAME}"
else
    echo "[INFO] Using system Python..."
fi

# 检查 CUDA 版本
echo "[INFO] Checking CUDA availability..."
if command -v nvidia-smi &> /dev/null; then
    echo "[INFO] NVIDIA GPU detected:"
    nvidia-smi --query-gpu=name,memory.total --format=csv,noheader
    CUDA_VERSION=$(nvidia-smi --query-gpu=driver_version --format=csv,noheader | head -1)
    echo "[INFO] Driver version: ${CUDA_VERSION}"
else
    echo "[WARNING] nvidia-smi not found. GPU may not be available."
fi

# 安装 PyTorch (with CUDA support)
echo "[INFO] Installing PyTorch..."
pip install torch>=2.4.0 torchvision>=0.19.0 torchaudio --index-url https://download.pytorch.org/whl/cu121

# 安装项目依赖
echo "[INFO] Installing project dependencies..."
pip install -r requirements.txt

# 安装 flash-attention (需要 CUDA)
echo "[INFO] Installing flash-attention..."
echo "[INFO] This may take several minutes to compile..."
pip install flash-attn --no-build-isolation

# 安装 modelscope 用于模型下载
echo "[INFO] Installing modelscope..."
pip install modelscope

# 验证安装
echo "[INFO] Verifying installation..."
python -c "
import torch
import transformers
import diffusers

print(f'PyTorch version: {torch.__version__}')
print(f'CUDA available: {torch.cuda.is_available()}')
if torch.cuda.is_available():
    print(f'CUDA version: {torch.version.cuda}')
    print(f'GPU count: {torch.cuda.device_count()}')
    for i in range(torch.cuda.device_count()):
        print(f'  GPU {i}: {torch.cuda.get_device_name(i)}')
print(f'Transformers version: {transformers.__version__}')
print(f'Diffusers version: {diffusers.__version__}')

try:
    import flash_attn
    print(f'Flash Attention: installed')
except ImportError:
    print('Flash Attention: NOT installed')
"

echo "========================================"
echo "[SUCCESS] Environment setup completed!"
echo ""
echo "Next steps:"
echo "  1. Download the model: bash down.sh"
echo "  2. Run inference: bash run.sh"
echo "========================================"
