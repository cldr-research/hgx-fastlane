#!/usr/bin/env bash
set -euo pipefail

cd /home/bootstrap/local/src/testing
. .venv/bin/activate

unset NIX_LD NIX_LD_LIBRARY_PATH || true
libstdcpp_dir="$(dirname "$(readlink -f "$(gcc -print-file-name=libstdc++.so.6)")")"
unset LD_LIBRARY_PATH || true
export LD_LIBRARY_PATH="$libstdcpp_dir"
export LD_PRELOAD="/lib64/libnvidia-ml.so.1:/lib64/libcuda.so.1"
export VLLM_TARGET_DEVICE=cuda
export CUDA_VISIBLE_DEVICES=0,1,2,3,4,5,6,7
export VLLM_LOGGING_LEVEL=DEBUG

python - <<'PY'
import os
import traceback

print("ENV_LD", os.environ.get("LD_LIBRARY_PATH"))
print("ENV_TARGET", os.environ.get("VLLM_TARGET_DEVICE"))
print("ENV_CUDA_VISIBLE", os.environ.get("CUDA_VISIBLE_DEVICES"))

print("--- torch ---")
import torch
print("torch", torch.__version__, "cuda", torch.version.cuda)
print("torch.cuda.is_available", torch.cuda.is_available())
print("torch.cuda.device_count", torch.cuda.device_count())

print("--- pynvml ---")
from vllm.utils.import_utils import import_pynvml
try:
    pynvml = import_pynvml()
    pynvml.nvmlInit()
    print("nvml_count", pynvml.nvmlDeviceGetCount())
    pynvml.nvmlShutdown()
except Exception as e:
    print("nvml_error", repr(e))
    traceback.print_exc()

print("--- platform ---")
from vllm.platforms import cuda_platform_plugin, resolve_current_platform_cls_qualname
try:
    print("cuda_plugin", cuda_platform_plugin())
except Exception as e:
    print("cuda_plugin_error", repr(e))
    traceback.print_exc()

try:
    print("resolved_platform", resolve_current_platform_cls_qualname())
except Exception as e:
    print("resolve_platform_error", repr(e))
    traceback.print_exc()
PY
