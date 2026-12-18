# Публикация .pkg на GitHub

## Самый простой способ (ручная сборка + upload)

Соберите `.pkg` на FreeBSD машине и загрузите в GitHub Release:

```sh
# 1) собрать
./scripts/build-pkg-from-binary.sh ./target/release/rustingstrata 1.8.6

# 2) залогиниться в gh (один раз)
gh auth login

# 3) создать релиз и загрузить pkg
./scripts/publish-github-release.sh v1.8.6-freebsd ./rustingstrata-1.8.6-FreeBSD-amd64.pkg owner/repo
```

Что делает `gh release create`:
- создаёт git tag/release на GitHub;
- прикрепляет файл `.pkg` как release asset (бинарный артефакт);
- asset можно скачать прямой ссылкой и установить через `pkg add`.

Полезные команды:

```sh
# список релизов
gh release list --repo owner/repo

# загрузить/заменить asset в существующем релизе
gh release upload v1.8.6-freebsd ./rustingstrata-1.8.6-FreeBSD-amd64.pkg --repo owner/repo --clobber

# скачать asset
gh release download v1.8.6-freebsd --repo owner/repo --pattern '*.pkg'
```

## Автоматизация через GitHub Actions

### Вариант 1: self-hosted FreeBSD runner (рекомендуется)

Если есть своя FreeBSD машина (как эта), подними self-hosted runner и собирай нативно.

Пример workflow (`.github/workflows/build-pkg.yml`):

```yaml
name: build-freebsd-pkg

on:
  push:
    tags:
      - 'v*-freebsd'
  workflow_dispatch:
    inputs:
      upstream_tag:
        description: 'Upstream RustingStrata tag (e.g. v1.8.6)'
        required: true

jobs:
  build:
    runs-on: [self-hosted, freebsd]
    steps:
      - uses: actions/checkout@v4

      - name: Install deps
        run: sudo pkg install -y rust vulkan-loader shaderc oniguruma pkgconf

      - name: Build upstream binary
        run: |
          TAG="${{ github.event.inputs.upstream_tag }}"
          git clone --depth 1 --branch "$TAG" https://github.com/RustingStudio/RustingStrata.git /tmp/rs
          cd /tmp/rs
          cargo build --release
          cp target/release/rustingstrata "$GITHUB_WORKSPACE/rustingstrata"

      - name: Package
        run: |
          VER="${{ github.event.inputs.upstream_tag }}"
          VER="${VER#v}"
          ./scripts/build-pkg-from-binary.sh ./rustingstrata "$VER"

      - name: Upload to release
        env:
          GH_TOKEN: ${{ secrets.GITHUB_TOKEN }}
        run: |
          TAG="${GITHUB_REF_NAME}"
          gh release upload "$TAG" ./*.pkg --clobber
```

### Вариант 2: `vmactions/freebsd-vm` (без своей FreeBSD машины)

Сборка внутри FreeBSD VM на GitHub-hosted Ubuntu runner (медленнее).

```yaml
name: build-freebsd-pkg-vm

on:
  workflow_dispatch:
    inputs:
      upstream_tag:
        description: 'Upstream RustingStrata tag (e.g. v1.8.6)'
        required: true

jobs:
  build:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Build in FreeBSD VM
        uses: vmactions/freebsd-vm@v1
        with:
          usesh: true
          prepare: |
            pkg install -y rust git curl vulkan-loader shaderc oniguruma pkgconf
          run: |
            set -e
            TAG="${{ github.event.inputs.upstream_tag }}"
            git clone --depth 1 --branch "$TAG" https://github.com/RustingStudio/RustingStrata.git /tmp/rs
            cd /tmp/rs
            cargo build --release
            cd "$GITHUB_WORKSPACE"
            VER="${TAG#v}"
            ./scripts/build-pkg-from-binary.sh /tmp/rs/target/release/rustingstrata "$VER"

      - name: Create release
        uses: softprops/action-gh-release@v2
        with:
          tag_name: ${{ github.event.inputs.upstream_tag }}-freebsd
          files: ./*.pkg
        env:
          GITHUB_TOKEN: ${{ secrets.GITHUB_TOKEN }}
```

## Примечания

- Для публичного репозитория release assets доступны без авторизации.
- Для приватного репозитория используйте `gh release download` с авторизованным `gh`.
- Имя asset должно быть уникальным в рамках релиза; `--clobber` заменяет существующий.
- Следите за лицензией upstream (RustingStrata License 1.0) при публикации бинарников.
