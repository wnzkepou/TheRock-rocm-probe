Set-Location .\..
$env:LIBHIPCXX_COPY_TO_BUILD = 'OFF'
ninja -C build-rocm1030 install-rocm -j 2
.\build_tools\install_ollama_rocm.ps1
