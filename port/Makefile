PORTNAME=	rustingstrata
DISTVERSION=	g20261220
PORTREVISION=	0
CATEGORIES=	misc
MASTER_SITES=	GH

MAINTAINER=	denis@localhost
COMMENT=	Pure-Rust inference engine for Qwen/DeepSeek/GLM GGUF models
WWW=		https://github.com/RustingStudio/RustingStrata

LICENSE=	RSL10
LICENSE_NAME=	RustingStrata License 1.0
LICENSE_FILE=	${WRKSRC}/LICENSE.md
LICENSE_PERMS=	dist-mirror pkg-mirror auto-accept no-pkg-sell
# BUILD_DEPENDS=	rustc>=1.99.0:lang/rust

USES=		cargo
USE_GITHUB=	yes
GH_ACCOUNT=	RustingStudio
GH_PROJECT=	RustingStrata
GH_TAGNAME=	main

LIB_DEPENDS=	libvulkan.so:graphics/vulkan-loader \
		libshaderc_shared.so:graphics/shaderc \
		libonig.so:devel/oniguruma
PLIST_FILES=	bin/rustingstrata

post-install:
	# 1.4.2 уже ставит bin/rustingstrata; старое имя strata поддерживаем для совместимости
	@if [ -f ${STAGEDIR}${PREFIX}/bin/strata ]; then ${MV} ${STAGEDIR}${PREFIX}/bin/strata ${STAGEDIR}${PREFIX}/bin/rustingstrata; fi
	${STRIP_CMD} ${STAGEDIR}${PREFIX}/bin/rustingstrata

.include <bsd.port.mk>
