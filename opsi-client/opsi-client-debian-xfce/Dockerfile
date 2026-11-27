FROM debian:13

LABEL maintainer="uib GmbH <info@uib.de>"

ENV TZ="Europe/Berlin"
ENV LC_ALL="en_US.UTF-8"
ENV LANG="en_US.UTF-8"
ENV LANGUAGE="en_US:en"

ARG DEBIAN_FRONTEND="noninteractive"

RUN apt-get update \
	&& apt-get --yes update \
	&& apt-get --yes dist-upgrade \
	&& apt-get --yes install --no-install-recommends \
		apt-transport-https \
		gnupg \
		wget \
		curl \
		psmisc \
		iproute2 \
		locales \
		neovim \
		fzf \
		nano \
		git \
		bzip2 \
		sudo \
		procps \
		netcat-openbsd \
		libnss3-tools \
		iputils-ping \
		ca-certificates \
		xfce4 \
		xfce4-terminal \
		mousepad \
		xorgxrdp \
		xrdp \
		davfs2 \
		rclone \
		fuse3 \
		zstd \
		dbus-x11 \
		openssh-server \
		supervisor \
		openssh-client \
		firefox-esr \
		lshw \
		dmidecode \
		pciutils \
		usbutils \
		lsb-release \
		cifs-utils \
		xterm \
		dnsutils \
		lsof \
		openssl \
		pkg-config \
		desktop-file-utils \
		libnotify-bin \
		libgtk2.0-0 \
		psmisc \
	&& apt-get clean \
	&& rm -rf /var/lib/apt/lists/*

RUN	sed -i 's/# en_US.UTF-8 UTF-8/en_US.UTF-8 UTF-8/' /etc/locale.gen \
	&& locale-gen \
	&& ln -snf "/usr/share/zoneinfo/${TZ}" /etc/localtime && echo "${TZ}" > /etc/timezone \
	&& adduser xrdp ssl-cert \
	&& useradd -m adminuser -p $(openssl passwd adminuser) -s /bin/bash -G sudo \
	&& cp /etc/X11/xrdp/xorg.conf /etc/X11 \
	&& sed -i "s#xrdp/xorg#xorg#g" /etc/xrdp/sesman.ini \
	&& rm -f /etc/ssh/ssh_host_* \
	&& rm -rf /etc/xrdp/rsakeys.ini

# opsi client agent + opsi-script packages, installed from here by entrypoint.sh on first start
ARG OPSI_PACKAGE_URL="https://opsipackages.43.opsi.org/stable/linux/localboot"
ARG OPSI_CLIENT_AGENT_VERSION="4.3.28.5-1"
ARG OPSI_SCRIPT_VERSION="4.12.22.0-1"
RUN set -e; cd /tmp; \
	for pkg in "opsi-linux-client-agent_${OPSI_CLIENT_AGENT_VERSION}" "opsi-script_${OPSI_SCRIPT_VERSION}"; do \
		wget -q "${OPSI_PACKAGE_URL}/${pkg}.opsi" "${OPSI_PACKAGE_URL}/${pkg}.opsi.md5"; \
		echo "$(cat ${pkg}.opsi.md5)  ${pkg}.opsi" | md5sum -c -; \
		mkdir -p "/opt/opsi-packages/${pkg%%_*}"; \
		tar -xf "${pkg}.opsi" --wildcards 'CLIENT_DATA.tar.*'; \
		tar -xf CLIENT_DATA.tar.* -C "/opt/opsi-packages/${pkg%%_*}"; \
		rm -f "${pkg}.opsi" "${pkg}.opsi.md5" CLIENT_DATA.tar.*; \
	done; \
	chmod -R ugo+x /opt/opsi-packages/opsi-linux-client-agent

COPY files/ /

VOLUME /home

EXPOSE 22 3389

CMD ["/entrypoint.sh"]
