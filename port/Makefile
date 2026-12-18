PORTNAME=	rustingstrata
DISTVERSION=	1.8.6
CATEGORIES=	misc

MAINTAINER=	denis@localhost
COMMENT=	Pure-Rust inference engine for Qwen/DeepSeek/GLM GGUF models
WWW=		https://github.com/RustingStudio/RustingStrata

LICENSE=	RSL10
LICENSE_NAME=	RustingStrata License 1.0
LICENSE_FILE=	${WRKSRC}/LICENSE.md
LICENSE_PERMS=	dist-mirror pkg-mirror auto-accept no-pkg-sell

LIB_DEPENDS=	libvulkan.so:graphics/vulkan-loader \
		libshaderc_shared.so:graphics/shaderc \
		libonig.so:devel/oniguruma

USES=		cargo
USE_GITHUB=	yes
GH_ACCOUNT=	RustingStudio
GH_PROJECT=	RustingStrata
GH_TAGNAME=	v${DISTVERSION}

# Cargo crates list is kept in Makefile.crates (regenerate via scripts/update-port.sh).
.sinclude "${.CURDIR}/Makefile.crates"

# The project ships a single binary: rustingstrata.
PLIST_FILES=	bin/rustingstrata

# If upstream archive/crate list drifts, refresh with:
#   make makesum
#   make cargo-crates > Makefile.crates
# (or use scripts/update-port.sh from this repo)

post-patch:
	# keep a copy-paste friendly hint in build logs when patching is needed
	@${ECHO_MSG} "===> Applying local FreeBSD patches (if any)"

post-install:
	@${STRIP_CMD} ${STAGEDIR}${PREFIX}/bin/rustingstrata

.include <bsd.port.mk>
