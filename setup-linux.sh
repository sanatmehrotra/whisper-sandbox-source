#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p .runtime/whisper
build_dir=$(mktemp -d)
trap 'rm -rf -- "$build_dir"' EXIT
if ! command -v cmake >/dev/null; then
  python3 -m venv "$build_dir/tools"
  "$build_dir/tools/bin/pip" install --quiet cmake==3.31.6
  export PATH="$build_dir/tools/bin:$PATH"
fi
curl -fsSL --retry 3 https://github.com/ggml-org/whisper.cpp/archive/5eaee0cc9024eb9e9a99469199920c8b7f5cb9ec.tar.gz -o "$build_dir/src.tar.gz"
tar -xzf "$build_dir/src.tar.gz" -C "$build_dir"
src="$build_dir/whisper.cpp-5eaee0cc9024eb9e9a99469199920c8b7f5cb9ec"
cmake -S "$src" -B "$build_dir/build" -DCMAKE_BUILD_TYPE=Release -DBUILD_SHARED_LIBS=OFF -DGGML_NATIVE=OFF -DWHISPER_BUILD_TESTS=OFF
cmake --build "$build_dir/build" --config Release --target whisper-server -j 2
install -m 755 "$build_dir/build/bin/whisper-server" .runtime/whisper/whisper-server
cp "$src/LICENSE" .runtime/whisper/LICENSE
cp "$src/samples/jfk.wav" .runtime/jfk.wav
cp samples/hinglish.wav .runtime/hinglish.wav
hash=be07e048e1e599ad46341c8d2a135645097a538221678b7acdd1b1919c6e1b21
if ! echo "$hash  .runtime/ggml-tiny.bin" | sha256sum --check --status; then
  curl -fsSL --retry 3 https://huggingface.co/ggerganov/whisper.cpp/resolve/main/ggml-tiny.bin -o "$build_dir/tiny.bin"
  echo "$hash  $build_dir/tiny.bin" | sha256sum --check
  mv "$build_dir/tiny.bin" .runtime/ggml-tiny.bin
fi
