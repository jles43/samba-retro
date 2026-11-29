
# Stage 1: Build environment
FROM debian/eol:lenny AS builder

RUN apt-get update
RUN apt-get install -y cpio patch
RUN apt-get install -y --no-install-recommends \
    build-essential \
    libpopt-dev

WORKDIR /build

COPY samba-3.0.37.tar.gz .
RUN tar xzf samba-3.0.37.tar.gz
COPY patches/0001-smb1-search-directory-cookies.patch /build/
RUN patch -d /build/samba-3.0.37 -p1 < /build/0001-smb1-search-directory-cookies.patch
COPY patches/0002-smb1-delete-zero-search-attributes.patch /build/
RUN patch -d /build/samba-3.0.37 -p1 < /build/0002-smb1-delete-zero-search-attributes.patch

WORKDIR /build/samba-3.0.37/source

RUN ./configure \
    --prefix=/opt/samba \
    --without-ldap \
    --without-ads \
    --without-krb5 \
    --without-winbind \
    --disable-cups

RUN make proto
RUN make -j6
RUN make install


# Stage 2: Runtime environment
FROM debian/eol:lenny-slim AS runtime

ARG SAMBA_USER=myuser
ARG SAMBA_UID=1001
ARG SAMBA_GID=100

RUN apt-get update && \
    apt-get install -y --no-install-recommends libpopt0 && \
    apt-get clean && \
    rm -rf /var/lib/apt/lists/*

COPY --from=builder /opt/samba /opt/samba

RUN useradd -u ${SAMBA_UID} -g ${SAMBA_GID} -d /nonexistent -s /bin/false ${SAMBA_USER}

ENV PATH="/opt/samba/sbin:/opt/samba/bin:${PATH}"

CMD ["smbd", "-V"]
