#!/bin/sh

[ -d /run/sshd ] || mkdir /run/sshd
[ -d /var/log/opsi-client-agent ] || mkdir -p /var/log/opsi-client-agent
[ -e ssh_host_ecdsa_key ] || dpkg-reconfigure openssh-server
[ -e /etc/xrdp/rsakeys.ini ] || xrdp-keygen xrdp auto
[ -n "${CLIENT_ADMIN_PASSWORD}" ] && echo "adminuser:${CLIENT_ADMIN_PASSWORD}" | chpasswd


opsi_ip=$(getent hosts opsi-server | cut -d' ' -f1)
if [ -n $opsi_ip ]; then
	domain=$(hostname -d)
	grep -v " opsi-server\\." /etc/hosts > /tmp/hosts
	echo "${opsi_ip}   opsi-server.${domain} opsi.${domain} opsi-server opsi" >> /tmp/hosts
	cat /tmp/hosts > /etc/hosts
	rm /tmp/hosts

	if wget --no-check-certificate -q "https://opsi.${domain}:4447/ssl/opsi-ca-cert.pem" -O /usr/local/share/ca-certificates/opsi_CA.crt; then
		update-ca-certificates
		for cert_db in $(find /home/*/.mozilla -name "cert*.db"); do
			cert_dir="$(dirname ${cert_db})"
			certutil -A -n "opsi CA" -t "TCu,Cuw,Tuw" -i /usr/local/share/ca-certificates/opsi_CA.crt -d "${cert_dir}"
		done
	fi
fi

# Install + register the opsi client agent from the packages baked into the image (first start only)
if [ ! -x /usr/bin/opsiclientd ]; then
	if [ -z "${OPSI_SERVICE_PASSWORD}" ]; then
		echo "OPSI_SERVICE_PASSWORD not set, skipping opsi client agent installation" 1>&2
	else
		service_url="https://opsi.$(hostname -d):4447"
		echo "Waiting for opsi service at ${service_url}" 1>&2
		for i in $(seq 1 60); do
			curl -sk -m 5 -o /dev/null "${service_url}/" && break
			sleep 5
		done
		/opt/opsi-packages/opsi-linux-client-agent/oca-installation-helper \
			--service-address "${service_url}" \
			--service-username "${OPSI_SERVICE_USERNAME:-adminuser}" \
			--service-password "${OPSI_SERVICE_PASSWORD}" \
			--client-id "$(hostname).$(hostname -d)" \
			--oca-package-source /opt/opsi-packages/opsi-linux-client-agent \
			--opsi-script-package-source /opt/opsi-packages/opsi-script \
			--finalize noreboot --non-interactive --no-gui \
			|| echo "opsi client agent installation failed, see /var/log/oca-installation-helper.log" 1>&2
	fi
fi

cat > /etc/supervisor/supervisord.conf <<EOF
[supervisord]
nodaemon=true
user=root
logfile=/var/log/supervisor/supervisord.log
pidfile=/var/run/supervisord.pid
childlogdir=/var/log/supervisor

[unix_http_server]
file=/var/run/supervisor.sock

[rpcinterface:supervisor]
supervisor.rpcinterface_factory = supervisor.rpcinterface:make_main_rpcinterface

[supervisorctl]
serverurl=unix:///var/run/supervisor.sock

[program:sshd]
command=/usr/sbin/sshd -D
autostart=true
autorestart=true
user=root
priority=400
stdout_logfile=/dev/stdout
stdout_logfile_maxbytes=0
stderr_logfile=/dev/stderr
stderr_logfile_maxbytes=0

[program:xrdp-sesman]
command=/usr/sbin/xrdp-sesman --nodaemon
autostart=true
autorestart=true
user=root
stdout_logfile=/dev/stdout
stdout_logfile_maxbytes=0
stderr_logfile=/dev/stderr
stderr_logfile_maxbytes=0

[program:xrdp]
command=/usr/sbin/xrdp --nodaemon
autostart=true
autorestart=true
user=root
stdout_logfile=/dev/stdout
stdout_logfile_maxbytes=0
stderr_logfile=/dev/stderr
stderr_logfile_maxbytes=0

[program:opsiclientd]
command=/usr/bin/opsiclientd
autostart=true
autorestart=true
user=root
stdout_logfile=/dev/stdout
stdout_logfile_maxbytes=0
stderr_logfile=/dev/stderr
stderr_logfile_maxbytes=0
EOF

exec /usr/bin/supervisord -c /etc/supervisor/supervisord.conf
