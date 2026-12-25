: "${TC:=/opt/tc}"
source "$TC/emsdk/emsdk_env.sh" >/dev/null 2>&1
export EMFLAGS="-Os -fwasm-exceptions -sSUPPORT_LONGJMP=wasm"
