# Utilizamos una imagen oficial de Ubuntu
FROM ubuntu:22.04

# Damos información sobre la imagen que estamos creando
LABEL \
    version="1.0" \
    description="Ubuntu + Apache2 + virtual host" \
    maintainer="usuarioBIRT <usuarioBIRT@birt.eus>"

# Actualizamos la lista de paquetes e instalamos nano y apache2
ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && \
    apt-get install -y \
    nano \
    apache2 \
    proftpd-basic \
    proftpd-mod-crypto \
    openssh-server \
    openssl \
    git && \
    rm -rf /var/lib/apt/lists/*

# Creamos y preparamos usuarios y sus directorios    
RUN mkdir -p /run/sshd /var/www/html/sitioprimero /var/www/html/sitiosegundo && \
    useradd -d /var/www/html/sitioprimero -s /usr/sbin/nologin lgsevilla1 && \
    echo 'lgsevilla1:lgsevilla123' | chpasswd && \
    useradd -d /var/www/html/sitiosegundo -s /bin/bash lgsevilla2 && \
    echo 'lgsevilla2:lgsevilla123' | chpasswd && \
    chown -R lgsevilla1:lgsevilla1 /var/www/html/sitioprimero && \
    chown -R lgsevilla2:lgsevilla2 /var/www/html/sitiosegundo

# Copiamos archivos al contenedor
COPY index1.html /var/www/html/sitioprimero/index.html
COPY index2.html /var/www/html/sitiosegundo/index.html
COPY sitio1.conf /etc/apache2/sites-available/
COPY sitio2.conf /etc/apache2/sites-available/
COPY sitio1.key /etc/ssl/private/
COPY sitio1.cer /etc/ssl/certs/

RUN chown -R lgsevilla1:lgsevilla1 /var/www/html/sitioprimero && \
    chown -R lgsevilla2:lgsevilla2 /var/www/html/sitiosegundo

RUN mkdir -p /root/.ssh /var/ftp

COPY gitkeys/id_ed25519 /root/.ssh/id_ed25519

RUN chmod 700 /root/.ssh && \
    chmod 600 /root/.ssh/id_ed25519 && \
    ssh-keyscan github.com >> /root/.ssh/known_hosts && \
    chmod 644 /root/.ssh/known_hosts && \
    GIT_SSH_COMMAND="ssh -i /root/.ssh/id_ed25519" git clone git@github.com:deaw-birt/UD3-ftp_anonimo.git /var/ftp/anonimo

# Copiamos la configuración de ProFTPD
RUN mkdir -p /etc/proftpd/certs /var/log/proftpd

COPY proftpd.conf /etc/proftpd/proftpd.conf
COPY tls.conf /etc/proftpd/tls.conf
COPY certs/proftpd.crt /etc/proftpd/certs/proftpd.crt
COPY certs/proftpd.key /etc/proftpd/certs/proftpd.key

RUN chmod 644 /etc/proftpd/certs/proftpd.crt && \
    chmod 600 /etc/proftpd/certs/proftpd.key

COPY start.sh /start.sh
RUN chmod +x /start.sh    

# Habilitamos los sitios y el módulo SSL
RUN a2ensite sitio1.conf && \
    a2ensite sitio2.conf && \
    a2enmod ssl

# Exponemos los puertos
EXPOSE 80
EXPOSE 443
EXPOSE 21
EXPOSE 22
EXPOSE 50000-50030

# Comando por defecto al iniciar el contenedor
CMD ["/start.sh"]
