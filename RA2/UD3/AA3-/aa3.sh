#!/bin/bash
# =====================================================================
#  AA3 · Servidor DNS BIND9 (Ubuntu Server)  ·  Biel Estruch Jimenez
#  Execució:  sudo bash aa3.sh
#  El script s'atura a cada bloc perquè facis la CAPTURA (Win+Shift+S).
# =====================================================================
set -u

XX="09"
DOM="serveis${XX}.test"

if [ "$(id -u)" -ne 0 ]; then echo "Executa-ho amb: sudo bash aa3.sh"; exit 1; fi

pausa() {
  printf '\a'
  if [ -n "${AUTO:-}" ]; then sleep "$AUTO"; else read -r -s _; fi
  clear
}
titol() { :; }
cmd()   { echo "root@nsl:~# $*"; eval "$@"; }

# ---------------- Dades de la xarxa (aula 2n A) ----------------
IFACE=enp0s3
SRV_IP=192.168.2.9
GW=192.168.2.254
NET=192.168.2
X=9
G=254
CLIENT_IP="${1:-192.168.2.10}"
Y=$(echo "$CLIENT_IP" | cut -d. -f4)
SEC_IP=192.168.2.6
WAYTOIT_PRIMARI="${2:-}"
REV="$(echo "$NET" | awk -F. '{print $3"."$2"."$1}').in-addr.arpa"
NETC=$(echo "$NET" | cut -d. -f3)
SERIAL="$(date +%Y%m%d)01"
XFER="$SEC_IP;"

clear
titol "DADES DEL LABORATORI"
cat <<EOF > /root/aa3_dades.txt
Domini (XX=$XX) : $DOM
Interfície      : $IFACE
Xarxa           : $NET.0/24   (C=$NETC)
Servidor nsl    : $SRV_IP     (X=$X)
Passarel·la gw  : $GW         (G=$G)
Client          : $CLIENT_IP  (Y=$Y)
Zona inversa    : $REV
Secundari       : ${SEC_IP:-(cap, es configura a classe)}
EOF
if [ -n "${AUTO:-}" ]; then sleep 6; else read -r -s _; fi
clear

# =====================================================================
# BLOC 1 · Nom i interfícies
# =====================================================================
hostnamectl set-hostname nsl
if grep -q '^127\.0\.1\.1' /etc/hosts; then
  sed -i "s/^127\.0\.1\.1.*/127.0.1.1 nsl.$DOM nsl/" /etc/hosts
else
  echo "127.0.1.1 nsl.$DOM nsl" >> /etc/hosts
fi
titol "BLOC 1.1 · Nom del servidor i interfícies"
cmd "cat /etc/hosts | head -2"
cmd hostname
cmd "hostname -f"
cmd "ip -br address"
cmd "ip route"
pausa "image-2 · hostname i interfícies"

# ---------------- 1.2 IP estàtica (Netplan) ----------------
NPFILE=$(ls /etc/netplan/*.yaml 2>/dev/null | head -1)
[ -z "$NPFILE" ] && NPFILE=/etc/netplan/50-cloud-init.yaml
[ -f "/root/$(basename "$NPFILE").orig" ] || cp "$NPFILE" "/root/$(basename "$NPFILE").orig"
mkdir -p /etc/cloud/cloud.cfg.d
echo "network: {config: disabled}" > /etc/cloud/cloud.cfg.d/99-disable-network-config.cfg

escriu_netplan() {
cat > "$NPFILE" <<EOF
network:
  version: 2
  renderer: networkd
  ethernets:
    $IFACE:
      dhcp4: false
      addresses:
        - $SRV_IP/24
      routes:
        - to: default
          via: $GW
      nameservers:
        addresses: [$1]
EOF
chmod 600 "$NPFILE"
}
escriu_netplan "8.8.8.8, 8.8.4.4"
titol "BLOC 1.2 · IP estàtica amb Netplan ($NPFILE)"
cmd "cat $NPFILE"
cmd "netplan apply"
sleep 3
pausa "image-3 · fitxer Netplan"

titol "BLOC 1.2 · Comprovacions de xarxa"
cmd "ip -br -4 addr"
cmd "ip -4 route"
cmd "ip -4 route get 8.8.8.8"
pausa "image-4 · IP i ruta"

# =====================================================================
# BLOC 2 · Instal·lar i protegir BIND9
# =====================================================================
titol "BLOC 2.1 · Instal·lació de BIND9"
apt-get update -qq
cmd "apt install -y bind9 bind9-utils dnsutils 2>/dev/null | tail -3"
cmd "named -v"
cmd "systemctl is-active named"
pausa "image-5 · instal·lació BIND9"

[ -f /root/named.conf.options.orig ] || cp /etc/bind/named.conf.options /root/named.conf.options.orig
cat > /etc/bind/named.conf.options <<EOF
acl "xarxa_local" {
    127.0.0.1;
    $NET.0/24;
};

options {
    directory "/var/cache/bind";

    recursion yes;
    allow-query { xarxa_local; };
    allow-recursion { xarxa_local; };
    allow-transfer { none; };
    listen-on { 127.0.0.1; $SRV_IP; };
    listen-on-v6 { none; };

    forwarders {
        8.8.8.8;
    };
    forward only;

    dnssec-validation auto;
};
EOF
titol "BLOC 2.2 · /etc/bind/named.conf.options"
cmd "cat /etc/bind/named.conf.options"
pausa "image-6 · named.conf.options"

titol "CAPTURA 1 · Identitat, xarxa i reenviament absolut"
cmd "named-checkconf"
systemctl restart named
cmd "systemctl status named --no-pager | head -5"
cmd "hostname -f"
cmd "ip -br -4 addr show $IFACE"
pausa "image-7"

titol "CAPTURA 1 · Consulta externa al BIND local (reenviador 8.8.8.8)"
cmd "dig @127.0.0.1 google.com A"
pausa "image-7b"

escriu_netplan "$SRV_IP"
netplan apply; sleep 3
titol "BLOC 1.2 · DNS del servidor = el seu propi BIND ($SRV_IP)"
cmd "cat $NPFILE"
cmd "resolvectl dns $IFACE"
cmd "resolvectl query google.com"
pausa "image-8 · DNS propi"

# =====================================================================
# BLOC 3 · Zones directa i inversa
# =====================================================================
mkdir -p /etc/bind/zones
[ -f /root/named.conf.local.orig ] || cp /etc/bind/named.conf.local /root/named.conf.local.orig
cat > /etc/bind/named.conf.local <<EOF
zone "$DOM" {
    type primary;
    file "/etc/bind/zones/db.$DOM";
    allow-transfer { $XFER };
    notify yes;
};

zone "$REV" {
    type primary;
    file "/etc/bind/zones/db.$NET";
    allow-transfer { $XFER };
    notify yes;
};

zone "escolapia.cat" {
    type forward;
    forwarders { 81.88.57.102; };
    forward only;
};
EOF

if [ -n "$WAYTOIT_PRIMARI" ]; then
cat >> /etc/bind/named.conf.local <<EOF

// Bloc 4 - Zona secundària
zone "waytoit.test" {
    type secondary;
    file "/var/cache/bind/db.waytoit.test";
    primaries { $WAYTOIT_PRIMARI; };
};
EOF
fi

cat > "/etc/bind/zones/db.$DOM" <<EOF
\$TTL 604800
@   IN  SOA nsl.$DOM. admin.$DOM. (
        $SERIAL ; serial
        3600       ; refresh
        900        ; retry
        2419200    ; expire
        86400 )    ; negative cache TTL

@       IN  NS      nsl.$DOM.
nsl     IN  A       $SRV_IP
gw      IN  A       $GW
client  IN  A       $CLIENT_IP
server  IN  CNAME   nsl.$DOM.
EOF

cat > "/etc/bind/zones/db.$NET" <<EOF
\$TTL 604800
@   IN  SOA nsl.$DOM. admin.$DOM. (
        $SERIAL
        3600
        900
        2419200
        86400 )

@       IN  NS      nsl.$DOM.
$X       IN  PTR     nsl.$DOM.
$G       IN  PTR     gw.$DOM.
$Y       IN  PTR     client.$DOM.
EOF
chown root:bind /etc/bind/zones/*; chmod 644 /etc/bind/zones/*

titol "BLOC 3.1 · /etc/bind/named.conf.local"
cmd "cat /etc/bind/named.conf.local"
pausa "image-9a · named.conf.local"

titol "BLOC 3.2/3.3 · Fitxers de zona"
cmd "cat /etc/bind/zones/db.$DOM"
pausa "image-9"

titol "BLOC 3.3 · Fitxer de zona inversa"
cmd "cat /etc/bind/zones/db.$NET"
pausa "image-9b"

titol "BLOC 3.4 · Validacions"
cmd "named-checkconf"
cmd "named-checkzone $DOM /etc/bind/zones/db.$DOM"
cmd "named-checkzone $REV /etc/bind/zones/db.$NET"
cmd "named-checkconf -z"
pausa "image-10 · validacions"

systemctl restart named; sleep 2
titol "BLOC 3.4 · Consultes zona directa"
cmd "dig @$SRV_IP nsl.$DOM A +noall +answer"
cmd "dig @$SRV_IP server.$DOM A +noall +answer"
cmd "dig @$SRV_IP gw.$DOM A +noall +answer"
cmd "dig @$SRV_IP client.$DOM A +noall +answer"
pausa "image-11 · zona directa"

titol "BLOC 3.4 · Consultes inverses i SOA"
cmd "dig @$SRV_IP -x $SRV_IP +noall +answer"
cmd "dig @$SRV_IP -x $CLIENT_IP +noall +answer"
cmd "dig @$SRV_IP -x $GW +noall +answer"
cmd "dig @$SRV_IP $DOM SOA +norecurse"
pausa "image-12 · inversa i SOA"

# =====================================================================
# BLOC 4 · Zona secundària (només a classe)
# =====================================================================
if [ -n "$WAYTOIT_PRIMARI" ]; then
  titol "BLOC 4.1 · waytoit.test com a secundària"
  rndc reload >/dev/null; sleep 2
  cmd "dig @$WAYTOIT_PRIMARI waytoit.test SOA +norecurse +noall +answer"
  cmd "rndc refresh waytoit.test"; sleep 3
  cmd "dig @127.0.0.1 waytoit.test SOA +norecurse +noall +comments +answer | grep -E 'flags|SOA'"
  cmd "ls -l /var/cache/bind/"
  pausa "image-13/14 · secundària waytoit.test"
fi

titol "BLOC 4.2"
cmd "grep allow-transfer /etc/bind/named.conf.local"
cmd "dig @$SRV_IP $DOM SOA +norecurse +noall +answer"
cmd "dig @$SEC_IP $DOM SOA +norecurse"
pausa "image-15"

# =====================================================================
# BLOC 5 · Reenviador condicional
# =====================================================================
titol "BLOC 5 · Reenviador condicional escolapia.cat -> 81.88.57.102"
cmd "tail -5 /etc/bind/named.conf.local"
cmd "named-checkconf"
pausa "image-16"

titol "BLOC 5 · Consulta escolapia.cat"
cmd "dig @$SRV_IP escolapia.cat NS"
pausa "image-16b"

titol "BLOC 5 · Comprovació amb nslookup"
cmd "nslookup -type=NS escolapia.cat $SRV_IP"
pausa "image-17 · reenviador condicional (nslookup)"

# =====================================================================
# BLOC 7 · Validació i diagnosi
# =====================================================================
titol "BLOC 7 · Validació i registres del servei"
cmd "named-checkconf"
cmd "named-checkzone $DOM /etc/bind/zones/db.$DOM"
cmd "named-checkzone $REV /etc/bind/zones/db.$NET"
cmd "systemctl status named --no-pager | head -5"
cmd "journalctl -u named -n 8 --no-pager"
pausa "image-21 · diagnosi"

echo
