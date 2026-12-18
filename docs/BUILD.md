# Сборка и обновление rustingstrata на FreeBSD

## 1) Зависимости

```sh
pkg install rust cmake ninja pkgconf vulkan-loader shaderc oniguruma git curl
```

(Для ports-сборки также нужен ports tree `/usr/ports`.)

## 2) Сборка через FreeBSD port (рекомендуемый путь)

```sh
# скопировать порт в ports tree
mkdir -p /usr/ports/misc/rustingstrata
cp -R port/* /usr/ports/misc/rustingstrata/

cd /usr/ports/misc/rustingstrata

# сгенерировать/обновить checksums
make makesum

# сборка + пакет
make clean package

# результат
ls -lh work/pkg/*.pkg
```

Установка:

```sh
make install clean
# или
pkg add work/pkg/rustingstrata-*.pkg
```

## 3) Быстрая сборка из исходников (без ports)

```sh
git clone https://github.com/RustingStudio/RustingStrata.git
cd RustingStrata
git checkout v1.8.6

# при необходимости применить локальный патч
patch -p0 < /path/to/rustingstrata-repo/port/files/patch-src_vulkan_mod.rs

cargo build --release
install -s -m 0755 target/release/rustingstrata /usr/local/bin/rustingstrata
rustingstrata --version
```

## 4) Обновление на новую версию

### Обновить порт

```sh
./scripts/update-port.sh v1.8.7
./scripts/fetch-crates-distinfo.sh v1.8.7   # на машине с доступом к crates.io
# или на FreeBSD с ports tree:
# cd /usr/ports/misc/rustingstrata && make makesum
```

Проверить сборку:

```sh
./scripts/build-local.sh
```

### Обновить установленный бинарник (быстро)

```sh
cd /path/to/RustingStrata
git fetch --tags
git checkout v1.8.7
cargo build --release
service rustingstrata stop   # если работает как сервис
install -s -m 0755 target/release/rustingstrata /usr/local/bin/rustingstrata
service rustingstrata start
rustingstrata --version
```

## 5) Упаковка бинарника в .pkg

```sh
./scripts/build-pkg-from-binary.sh /usr/local/bin/rustingstrata 1.8.6
# получим rustingstrata-1.8.6-FreeBSD-amd64.pkg
```

## 6) Публикация .pkg на GitHub

См. `docs/GITHUB_ACTIONS.md`. Коротко:

```sh
gh auth login
./scripts/publish-github-release.sh v1.8.6-freebsd ./rustingstrata-1.8.6-FreeBSD-amd64.pkg owner/repo
```

Или вручную:

```sh
gh release create v1.8.6-freebsd ./rustingstrata-1.8.6-FreeBSD-amd64.pkg \
  --repo owner/repo \
  --title "rustingstrata 1.8.6 (FreeBSD pkg)" \
  --notes "Native FreeBSD package"
```

## 7) Проверка после установки

```sh
rustingstrata --version
rustingstrata info --model /path/to/model.gguf
rustingstrata serve --model /path/to/model.gguf --host 127.0.0.1 --port 8080
curl -s http://127.0.0.1:8080/health
```
