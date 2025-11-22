content:
  cd content && odin run .

build: build-dir
  odin build tekelili -out:build/tekelili-dev

build-dir:
  mkdir -p build

build-debug: build-dir
  odin build tekelili -out:build/tekelili-debug -debug

debug:
  just build-debug

release: build-dir
  odin build tekelili -out:build/tekelili -o:speed
