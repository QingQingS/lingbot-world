#!/bin/bash
# ============================================
# LingBot-World Model Download Script
# 从 ModelScope 下载模型权重
# ============================================

set -e

MODEL_ID="Robbyant/lingbot-world-base-cam"
LOCAL_DIR="./lingbot-world-base-cam"

echo "========================================"
echo "LingBot-World Model Downloader"
echo "========================================"
echo "Model: ${MODEL_ID}"
echo "Target Directory: ${LOCAL_DIR}"
echo "========================================"

# 检查 modelscope 是否安装
if ! python -c "import modelscope" 2>/dev/null; then
    echo "[INFO] Installing modelscope..."
    pip install modelscope -q
fi

# 创建目标目录
mkdir -p "${LOCAL_DIR}"

echo "[INFO] Starting download from ModelScope..."
echo "[INFO] This may take a while depending on your network speed..."

# 使用 modelscope 下载模型
python -c "
from modelscope import snapshot_download
import os

model_dir = snapshot_download(
    '${MODEL_ID}',
    local_dir='${LOCAL_DIR}',
    revision='master'
)
print(f'[SUCCESS] Model downloaded to: {model_dir}')
"

# 验证下载
if [ -d "${LOCAL_DIR}" ] && [ "$(ls -A ${LOCAL_DIR})" ]; then
    echo "========================================"
    echo "[SUCCESS] Model download completed!"
    echo "Downloaded files:"
    ls -lh "${LOCAL_DIR}"
    echo "========================================"
else
    echo "[ERROR] Download failed or directory is empty!"
    exit 1
fi
