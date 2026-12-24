FROM golang:1.26

RUN mkdir -p /srp-go/config
ADD . /srp-go
WORKDIR /srp-go

# Installs libvips + required libraries
RUN export DEBIAN_FRONTEND=noninteractive && \
  >/dev/null apt-get update && \
  >/dev/null apt-get install --no-install-recommends -y \
    ca-certificates meson build-essential curl \
    libglib2.0-dev-bin libjpeg62-turbo-dev libpng-dev \
    libwebp-dev libtiff5-dev libgif-dev libexif-dev libxml2-dev libpoppler-glib-dev \
    swig libmagickwand-dev libpango1.0-dev libmatio-dev libopenslide-dev libcfitsio-dev \
    libgsf-1-dev libfftw3-dev liborc-0.4-dev-bin librsvg2-dev libimagequant-dev libheif-dev && \
  rm -rfv /var/lib/apt/lists/*

ARG LIBVIPS_VERSION=8.19.0

# (TODO 2026-12-24): Add --namingscheme platform to meson setup build step once ≥1.10.0 is available on Ubuntu
RUN set -v && \
  cd /tmp && \
  curl -fsSLO https://github.com/libvips/libvips/releases/download/v${LIBVIPS_VERSION}/vips-${LIBVIPS_VERSION}.tar.xz && \
  tar Jvxf vips-${LIBVIPS_VERSION}.tar.xz && \
  cd /tmp/vips-${LIBVIPS_VERSION} && \
    export CFLAGS="-g -O3" CXXFLAGS="-D_GLIBCXX_USE_CXX11_ABI=0 -g -O3" && \
    meson setup build \
      --prefix "/usr/local" \
      -Ddebug=false -Doptimization=3 \
      -Dintrospection=disabled -Ddeprecated=true \
      -Dexamples=false -Ddocs=false -Dcpp-docs=false && \
    cd build/ && \
    meson compile -j8 -v && \
    meson install && \
  ldconfig

ENV ADDRESS "localhost:6060"
ENV MAXBODYSIZE "104857600"

RUN go build -o srp-bin .
CMD /srp-go/srp-bin -maxbodysize $MAXBODYSIZE -addr $ADDRESS
