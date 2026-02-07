#!/bin/bash
# ============================================
# LingBot-World Runner with Error Logging
# 带有错误日志记录功能的运行脚本
# ============================================

# 获取脚本所在目录
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

# 日志目录和文件
LOG_DIR="logs"
TIMESTAMP=$(date +"%Y%m%d_%H%M%S")
ERROR_LOG="${LOG_DIR}/errors_${TIMESTAMP}.md"
FULL_LOG="${LOG_DIR}/full_${TIMESTAMP}.log"

# 创建日志目录
mkdir -p "${LOG_DIR}"

# 初始化错误日志文件
init_error_log() {
    cat > "${ERROR_LOG}" << EOF
# LingBot-World Error Log

- **Timestamp**: $(date '+%Y-%m-%d %H:%M:%S')
- **Host**: $(hostname)
- **GPU Info**: $(nvidia-smi --query-gpu=name --format=csv,noheader 2>/dev/null || echo "N/A")
- **CUDA Version**: $(nvidia-smi --query-gpu=driver_version --format=csv,noheader 2>/dev/null | head -1 || echo "N/A")
- **Python Version**: $(python --version 2>&1)
- **PyTorch Version**: $(python -c "import torch; print(torch.__version__)" 2>/dev/null || echo "N/A")
- **Command**: \`$@\`

---

EOF
}

# 解析错误并写入 markdown
parse_and_log_error() {
    local error_content="$1"
    local error_type="Unknown Error"

    # 错误分类
    if echo "$error_content" | grep -qi "CUDA out of memory\|OOM\|OutOfMemoryError"; then
        error_type="CUDA Memory Error"
    elif echo "$error_content" | grep -qi "ModuleNotFoundError\|ImportError"; then
        error_type="Import/Module Error"
    elif echo "$error_content" | grep -qi "FileNotFoundError\|No such file"; then
        error_type="File Not Found Error"
    elif echo "$error_content" | grep -qi "RuntimeError"; then
        error_type="Runtime Error"
    elif echo "$error_content" | grep -qi "ValueError"; then
        error_type="Value Error"
    elif echo "$error_content" | grep -qi "TypeError"; then
        error_type="Type Error"
    elif echo "$error_content" | grep -qi "AssertionError"; then
        error_type="Assertion Error"
    elif echo "$error_content" | grep -qi "ConnectionError\|TimeoutError"; then
        error_type="Network Error"
    elif echo "$error_content" | grep -qi "PermissionError"; then
        error_type="Permission Error"
    fi

    # 提取 Python traceback
    local traceback=$(echo "$error_content" | grep -A 100 "Traceback" | head -50)

    # 写入错误日志
    cat >> "${ERROR_LOG}" << EOF

## Error: ${error_type}

**Time**: $(date '+%Y-%m-%d %H:%M:%S')

### Error Message

\`\`\`
${error_content}
\`\`\`

### Traceback

\`\`\`python
${traceback}
\`\`\`

---

EOF
}

# 运行命令并捕获输出
run_with_logging() {
    echo "[INFO] Starting LingBot-World..."
    echo "[INFO] Error log: ${ERROR_LOG}"
    echo "[INFO] Full log: ${FULL_LOG}"
    echo ""

    # 初始化日志
    init_error_log "$@"

    # 执行命令，同时输出到终端和日志文件
    # 使用 tee 同时显示和保存输出
    {
        "$@" 2>&1
        EXIT_CODE=$?
    } | tee "${FULL_LOG}"

    # 从日志中提取错误
    if [ -f "${FULL_LOG}" ]; then
        # 检查是否有错误
        if grep -qi "error\|exception\|traceback\|failed" "${FULL_LOG}"; then
            echo ""
            echo "[WARNING] Errors detected! Parsing and logging..."

            # 提取错误相关内容
            ERROR_CONTENT=$(grep -B 5 -A 20 -i "error\|exception\|traceback" "${FULL_LOG}" | head -100)

            if [ -n "$ERROR_CONTENT" ]; then
                parse_and_log_error "$ERROR_CONTENT"
                echo "[INFO] Error details saved to: ${ERROR_LOG}"
            fi
        fi
    fi

    # 添加运行状态到日志
    if [ ${EXIT_CODE:-0} -eq 0 ]; then
        cat >> "${ERROR_LOG}" << EOF

## Run Status: SUCCESS

The command completed successfully at $(date '+%Y-%m-%d %H:%M:%S').

EOF
    else
        cat >> "${ERROR_LOG}" << EOF

## Run Status: FAILED (Exit Code: ${EXIT_CODE:-1})

The command failed at $(date '+%Y-%m-%d %H:%M:%S').

Please review the errors above and consult the full log at: \`${FULL_LOG}\`

EOF
    fi

    return ${EXIT_CODE:-0}
}

# 默认运行参数
DEFAULT_CMD="torchrun --nproc_per_node=8 generate.py --task i2v-A14B --size 480*832 --ckpt_dir lingbot-world-base-cam --image examples/00/image.jpg --action_path examples/00 --dit_fsdp --t5_fsdp --ulysses_size 8 --frame_num 81"

# 显示帮助
show_help() {
    cat << EOF
LingBot-World Runner with Error Logging

Usage:
  bash run.sh [options] [-- custom_command]

Options:
  -h, --help      Show this help message
  -d, --default   Run with default 480P settings
  -7, --720p      Run with 720P settings
  -t, --test      Run a quick test (fewer frames)
  --              Pass custom command after this

Examples:
  bash run.sh -d                    # Run default 480P
  bash run.sh -7                    # Run 720P
  bash run.sh -t                    # Quick test
  bash run.sh -- python test.py    # Custom command

Error logs are saved to: logs/errors_*.md
Full logs are saved to: logs/full_*.log
EOF
}

# 主逻辑
case "${1:-}" in
    -h|--help)
        show_help
        ;;
    -d|--default)
        run_with_logging torchrun --nproc_per_node=8 generate.py \
            --task i2v-A14B \
            --size 480*832 \
            --ckpt_dir lingbot-world-base-cam \
            --image examples/00/image.jpg \
            --action_path examples/00 \
            --dit_fsdp --t5_fsdp \
            --ulysses_size 8 \
            --frame_num 81 \
            --prompt "The video presents a soaring journey through a fantasy jungle."
        ;;
    -7|--720p)
        run_with_logging torchrun --nproc_per_node=8 generate.py \
            --task i2v-A14B \
            --size 720*1280 \
            --ckpt_dir lingbot-world-base-cam \
            --image examples/00/image.jpg \
            --action_path examples/00 \
            --dit_fsdp --t5_fsdp \
            --ulysses_size 8 \
            --frame_num 81 \
            --prompt "The video presents a soaring journey through a fantasy jungle."
        ;;
    -t|--test)
        run_with_logging torchrun --nproc_per_node=1 generate.py \
            --task i2v-A14B \
            --size 480*832 \
            --ckpt_dir lingbot-world-base-cam \
            --image examples/00/image.jpg \
            --frame_num 17 \
            --prompt "A simple test video."
        ;;
    --)
        shift
        run_with_logging "$@"
        ;;
    "")
        show_help
        ;;
    *)
        # 直接运行传入的命令
        run_with_logging "$@"
        ;;
esac
