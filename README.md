# RustingStrata — FreeBSD port / пакет

Репозиторий содержит FreeBSD-порт и скрипты для сборки/обновления [RustingStrata](https://github.com/RustingStudio/RustingStrata) — pure-Rust inference engine для Qwen/DeepSeek/GLM GGUF моделей (Vulkan/CUDA/HIP, OpenAI-compatible API).

## Что внутри

- `port/` — FreeBSD ports-скелет (`Makefile`, `Makefile.crates`, `distinfo`, `pkg-descr`, патчи)
- `scripts/update-port.sh` — обновление порта на новую версию (tag), регенерация `distinfo`/`Makefile.crates`
- `scripts/build-local.sh` — локальная сборка через ports framework (`make package`)
- `scripts/build-pkg-from-binary.sh` — упаковка уже собранного бинарника в `.pkg`
- `scripts/publish-github-release.sh` — публикация `.pkg` в GitHub Release (через `gh`)
- `freebsd/files/` — примеры `rc.d`, `env`, `preset.toml`

## Быстрая сборка (локально, на FreeBSD)

Требования: Rust toolchain (`lang/rust` или rustup), `vulkan-loader`, `shaderc`, `oniguruma`, `pkgconf`.

```sh
# через ports framework (рекомендуется)
cd /usr/ports/misc/rustingstrata   # или скопировать port/ туда
cp -R /path/to/repo/port/* /usr/ports/misc/rustingstrata/
make makesum        # при первом обновлении / если distinfo не совпадает
make package        # соберёт и положит pkg в work/pkg/
```

Готовый пакет будет в `work/pkg/rustingstrata-<ver>.pkg`.

### Локальная установка из порта

```sh
make install clean
# или
pkg add work/pkg/rustingstrata-*.pkg
```

## Сборка бинарника без ports framework (быстро, для обновления)

```sh
# зависимости
pkg install rust vulkan-loader shaderc oniguruma pkgconf

# исходники
git clone https://github.com/RustingStudio/RustingStrata.git
cd RustingStrata
git checkout v1.8.6   # нужный тег

# сборка (release)
cargo build --release

# бинарник
install -s -m 0755 target/release/rustingstrata /usr/local/bin/rustingstrata
/usr/local/bin/rustingstrata --version
```

> Примечание: на FreeBSD может понадобиться патч Vulkan memory budget (несколько device-local heap).
> См. `port/files/patch-src_vulkan_mod.rs`. Перед сборкой:
> `patch -p0 < /path/to/repo/port/files/patch-src_vulkan_mod.rs` (из корня исходников, при необходимости подправить путь).

## Обновление порта на новую версию

```sh
./scripts/update-port.sh v1.8.6
```

Скрипт:
1. обновляет `DISTVERSION`/`GH_TAGNAME` в `port/Makefile`;
2. скачивает tarball релиза и считает SHA256;
3. генерирует `Makefile.crates` из `Cargo.lock` тега;
4. пересчитывает `distinfo` (через `make makesum` если есть ports tree, иначе частично).

После обновления проверьте сборку:

```sh
cp -R port /usr/ports/misc/rustingstrata
cd /usr/ports/misc/rustingstrata
make clean makesum package
```

## Упаковка готового бинарника в .pkg

Если бинарник уже собран (например, `cargo build --release`), можно упаковать его без ports:

```sh
./scripts/build-pkg-from-binary.sh ./target/release/rustingstrata 1.8.6
# -> rustingstrata-1.8.6-FreeBSD.pkg
```

## Публикация скомпилированного .pkg на GitHub

### Вариант A: GitHub Release (рекомендуется)

Требуется `gh` (GitHub CLI) и авторизация (`gh auth login`).

```sh
# создать релиз в своём репозитории и загрузить pkg
./scripts/publish-github-release.sh v1.8.6-freebsd ./rustingstrata-1.8.6-FreeBSD.pkg
```

Или вручную:

```sh
# в репозитории с портом
git tag v1.8.6-freebsd
git push origin v1.8.6-freebsd

gh release create v1.8.6-freebsd \
  --title "rustingstrata 1.8.6 (FreeBSD)" \
  --notes "FreeBSD amd64 pkg built from RustingStrata v1.8.6" \
  ./rustingstrata-1.8.6-FreeBSD.pkg
```

Загрузить asset в существующий релиз:

```sh
gh release upload v1.8.6-freebsd ./rustingstrata-1.8.6-FreeBSD.pkg --clobber
```

### Вариант B: GitHub Actions (сборка на CI)

Для автоматической сборки нужны FreeBSD runner (`vmactions/freebsd-vm` в GitHub Actions) или self-hosted runner.
Пример workflow см. в `docs/GITHUB_ACTIONS.md`.

Важно: стандартные `ubuntu-latest` runners не собирают нативный FreeBSD pkg. Реальные варианты:
- self-hosted FreeBSD runner (проще всего для вашего окружения);
- `cross-platform-actions/action` / `vmactions/freebsd-vm` (медленнее, но без своей машины);
- собирать на своей FreeBSD машине и публиковать asset через `gh`.

## Установка опубликованного pkg

```sh
fetch https://github.com/<owner>/<repo>/releases/download/v1.8.6-freebsd/rustingstrata-1.8.6-FreeBSD.pkg
pkg add ./rustingstrata-1.8.6-FreeBSD.pkg
```

## Запуск (serve)

Пример rc.d и конфига — в `freebsd/files/`.

Минимальный запуск вручную:

```sh
/usr/local/bin/rustingstrata serve \
  --model /usr/local/models/qwen4/model.gguf \
  --host 0.0.0.0 --port 8080
```

Проверка:

```sh
curl -s http://127.0.0.1:8080/health
curl -s http://127.0.0.1:8080/v1/models
```

## Бенчмарки (FreeBSD, Vulkan)

Окружение:
- GPU: AMD Instinct MI50 32GB (gfx906, Vulkan/RADV VEGA20)
- Модель: `Qwen4-35B-A3B-UD-Q4_K_M` (Unsloth, UD Q4_K_M), запуск в конфигурации shard 1 + PLE (`--ple Qwen4-35B-A3B-engram-Q8_0.gguf_file`), как в сервисе
- Команда: `rustingstrata bench --model .../Qwen4-35B-A3B-UD-Q4_K_M-00001-of-00002.gguf --ple .../Qwen4-35B-A3B-engram-Q8_0.gguf_file --gpu --ctx 512 --chunk 512 --vram-margin 0 --reps 3`

| Сборка (снапшот) | Версия | pp512 prefill, tok/s | pp512 decode (tg128), tok/s | pp4096 prefill, tok/s | pp4096 decode (tg128), tok/s |
|---|---:|---:|---:|---:|---:|
| g20261213 | 1.8.2 | 612.9 (524.8-658.5) | 69.6 (65.8-71.5) | 654.7 (653.6-656.1) | 64.2 (58.8-67.0) |
| g20261217 | 1.8.5 | 653.7 (648.7-657.0) | 72.0 (71.8-72.2) | 654.0 (653.7-654.3) | 67.8 (67.7-67.9) |
| g20261221 | 1.8.7 | 652.2 (647.3-655.5) | 77.1 (76.8-77.3) | 653.2 (652.7-653.7) | 72.1 (72.0-72.3) |

Примечание: замер GPU-only (Vulkan). Decode растёт по версиям в этом режиме; prefill стабилен после g20261217.

## Заметки

- На Vulkan (AMD gfx906/MI50) полезны `STRATA_KV_HOST=all`, ограничение `parallel`, настройка `mtp` (см. память/эксплуатационные заметки).
- Патч `patch-src_vulkan_mod.rs` исправляет подсчёт VRAM при нескольких device-local heap (Vulkan budget).
- Лицензия upstream: RustingStrata License 1.0 (см. `LICENSE.md` в исходниках). Учитывайте ограничения при распространении бинарников.
