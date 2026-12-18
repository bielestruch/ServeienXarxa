# AA3 - Servidor DNS amb BIND9 a Linux


La pràctica l'he fet a l'aula, a la xarxa 192.168.2.0/24. La prova d'escolapia.cat (bloc 5) també l'he fet a casa perquè a l'escola no funciona.



---

## Bloc 0. Màquines virtuals

He fet servir dues màquines virtuals a VirtualBox.

Servidor (AA3-DNS-Server):

- Ubuntu Server 24.04.5
- 4 GB de RAM, 2 CPU i 25 GB de disc
- Adaptador pont amb la targeta de l'ordinador de l'aula
- Usuari biel i OpenSSH instal·lat

Client (Zorin):

- Zorin OS
- Adaptador 1 en pont amb la targeta de l'ordinador de l'aula
- Adaptador 2 en només amfitrió
- Usuari biel_estruch

Amb l'adaptador pont les dues màquines

---

## Bloc 1. Preparar Ubuntu Server

### 1.1 Nom del servidor

```bash
sudo hostnamectl set-hostname nsl
sudo nano /etc/hosts      # 127.0.1.1 nsl.serveis09.test nsl
hostname
hostname -f
ip -br address
ip route
```

![alt text](IMG/image-2.png)

El nom del servidor és nsl i el nom complet és nsl.serveis09.test. La targeta de xarxa es diu enp0s3. Encara no hi ha ruta per defecte perquè la IP fixa la poso al pas següent.

### 1.2 IP fixa amb Netplan

He editat /etc/netplan/50-cloud-init.yaml amb nano. Hi he posat la IP 192.168.2.9/24, la passarel·la 192.168.2.254 i els DNS 8.8.8.8 i 8.8.4.4. Després he fet netplan apply.

![alt text](IMG/image-3.png)

```bash
ip -br -4 addr
ip -4 route
ip -4 route get 8.8.8.8
```

![alt text](IMG/image-4.png)

Ara el servidor té la IP 192.168.2.9 i la ruta per defecte va per 192.168.2.254.

---

## Bloc 2. Instal·lar BIND9

### 2.1 Instal·lació

```bash
sudo apt update
sudo apt install bind9 bind9-utils dnsutils
named -v
systemctl is-active named
```

![alt text](IMG/image-5.png)

BIND està instal·lat (versió 9.18.39) i el servei named està actiu.

### 2.2 Opcions de BIND

Fitxer /etc/bind/named.conf.options:

![alt text](IMG/image-6.png)

He fet una ACL que es diu xarxa_local amb 127.0.0.1 i la xarxa 192.168.2.0/24. Només aquests equips poden fer consultes. Amb forwarders 8.8.8.8 i forward only, els dominis de fora es pregunten a 8.8.8.8. Amb allow-transfer none no es pot copiar cap zona si no ho dic.

### Captura 1. Identitat, xarxa i reenviament

```bash
sudo named-checkconf
sudo systemctl restart bind9
sudo systemctl status bind9
```

![alt text](IMG/image-7.png)

named-checkconf no dona errors i el servei està en marxa.

```bash
dig @127.0.0.1 google.com A
```

![alt text](IMG/image-7b.png)

La consulta la respon el meu BIND (127.0.0.1) amb NOERROR, o sigui que el reenviador funciona. Surt forcesafesearch.google.com perquè l'escola obliga a fer servir la cerca segura de Google.

### DNS del servidor

Quan BIND ja funcionava he canviat el DNS del Netplan per 192.168.2.9, perquè el servidor es pregunti a ell mateix. Ho he comprovat amb resolvectl:

![alt text](IMG/image-8.png)

Ara el servidor fa servir el seu BIND i google.com es resol bé.

---

## Bloc 3. Zones directa i inversa

### 3.1 Declarar les zones

```bash
sudo mkdir -p /etc/bind/zones
sudo nano /etc/bind/named.conf.local
```

![alt text](IMG/image-22.png)

He posat la zona directa serveis09.test i la inversa 2.168.192.in-addr.arpa com a primary. La inversa és la xarxa 192.168.2 al revés. Només deixo copiar les zones al servidor del company (192.168.2.6). En aquest fitxer també hi ha escolapia.cat (bloc 5) i waytoit.test (bloc 4).

### 3.2 Zona directa

Fitxer /etc/bind/zones/db.serveis09.test:

![alt text](IMG/image-9.png)

Hi ha el SOA amb el serial 2026121801, el NS nsl.serveis09.test. i els registres A de nsl (192.168.2.9), gw (192.168.2.254) i client (192.168.2.217). També hi ha server, que és un CNAME de nsl. Els noms complets acaben amb punt.

### 3.3 Zona inversa

Fitxer /etc/bind/zones/db.192.168.2:

![alt text](IMG/image-9b.png)

Hi ha els PTR de les tres IP. Només es posa l'últim número de la IP (9, 254 i 217).

### 3.4 Comprovacions

```bash
sudo named-checkconf
sudo named-checkzone serveis09.test /etc/bind/zones/db.serveis09.test
sudo named-checkzone 2.168.192.in-addr.arpa /etc/bind/zones/db.192.168.2
sudo named-checkconf -z
```

### Captura 2. Zones directa i inversa

![alt text](IMG/image-10.png)

Les dues zones donen OK i es carreguen amb el serial 2026121801.

```bash
dig @192.168.2.9 nsl.serveis09.test A
dig @192.168.2.9 server.serveis09.test A
dig @192.168.2.9 gw.serveis09.test A
dig @192.168.2.9 client.serveis09.test A
```

![alt text](IMG/image-11.png)

Tots els noms donen la seva IP. server és un àlies de nsl i també dona 192.168.2.9.

```bash
dig @192.168.2.9 -x 192.168.2.9
dig @192.168.2.9 -x 192.168.2.217
dig @192.168.2.9 -x 192.168.2.254
dig @192.168.2.9 serveis09.test SOA +norecurse
```

![alt text](IMG/image-12.png)

Les consultes inverses donen el nom de cada IP. El SOA surt amb NOERROR i amb la marca aa, això vol dir que el meu servidor és el responsable de la zona.

---

## Bloc 4. Zona secundària

### 4.1 Secundari de waytoit.test

He afegit això a /etc/bind/named.conf.local (es veu a la captura del 3.1):

```
zone "waytoit.test" {
    type secondary;
    file "/var/cache/bind/db.waytoit.test";
    primaries { 192.168.2.254; };
};
```

Ho he comprovat des del client Zorin preguntant al primari:

```bash
nslookup -type=SOA waytoit.test 192.168.2.254
```

![alt text](IMG/image-13.png)

No funciona. Surt connection refused perquè la IP 192.168.2.254 és el router de la classe, i el router no té DNS. Per això no em puc copiar la zona waytoit.test. Em falta saber la IP bona.

### 4.2 Copiar la meva zona al company

A les meves zones he posat allow-transfer { 192.168.2.6; }; perquè només el company pugui copiar-les.

```bash
nslookup -type=SOA serveis09.test 192.168.2.9
nslookup -type=SOA serveis09.test 192.168.2.6
```

![alt text](IMG/image-15.png)

El meu servidor funciona, però el del company no respon (timed out). Això és perquè el company encara no ho tenia configurat.

Després el company ha engegat el seu BIND i ho he tornat a provar:

![alt text](IMG/image-15b.png)

Ara el seu servidor ja respon, però diu NXDOMAIN. Vol dir que el seu BIND funciona però encara no té la meva zona serveis09.test. Li falta afegir la zona secundària.

També he comprovat la zona del company (és el número 6, el seu domini és serveis06.test):

```bash
nslookup -type=SOA serveis06.test 192.168.2.6
```

![alt text](IMG/image-15c.png)

El servidor del company respon amb el SOA de serveis06.test (serial 2026121701), o sigui que el seu DNS funciona.

---

## Bloc 5. Reenviador condicional

He afegit això a /etc/bind/named.conf.local:

```
zone "escolapia.cat" {
    type forward;
    forwarders { 81.88.57.102; };
    forward only;
};
```

```bash
sudo named-checkconf
sudo systemctl restart bind9
```

![alt text](IMG/image-16.png)

No surt cap error.

Prova feta a casa (allà el servidor tenia la IP 192.168.0.24):

```bash
dig @192.168.0.24 escolapia.cat NS
```

![alt text](IMG/image-16b.png)

Surt NOERROR amb els servidors dns1.nominalia.com i dns2.nominalia.com. Les consultes d'escolapia.cat van al 81.88.57.102 i no al 8.8.8.8.

```
nslookup -type=NS escolapia.cat 192.168.0.24
```

![alt text](IMG/image-17.png)

Amb nslookup surt el mateix. Posa Non-authoritative answer perquè el meu servidor només passa la pregunta, no és el responsable d'escolapia.cat.

Prova feta a l'aula (servidor 192.168.2.9):

![alt text](IMG/image-16c.png)

A l'aula surt timed out i SERVFAIL. La configuració és la mateixa, però la xarxa de l'escola no deixa fer consultes DNS al 81.88.57.102.

---

## Bloc 6. Client

El client és una màquina virtual amb Zorin OS (usuari biel_estruch). He posat l'adaptador en mode pont i he configurat la xarxa amb nmcli: IP 192.168.2.217/24, passarel·la 192.168.2.254 i DNS 192.168.2.9 (el meu servidor).

```bash
nmcli con mod "Wired connection 1" ipv4.method manual ipv4.addresses 192.168.2.217/24 ipv4.gateway 192.168.2.254 ipv4.dns 192.168.2.9
nmcli con up "Wired connection 1"
ip -br -4 address
ip route
nmcli -f IP4.ADDRESS,IP4.GATEWAY,IP4.DNS device show enp0s3
```

![alt text](IMG/image-18.png)

Proves des del client. Surt 127.0.0.53 perquè Zorin pregunta primer a un resolvedor local i aquest pregunta al meu servidor.

```bash
nslookup nsl.serveis09.test
nslookup server.serveis09.test
nslookup 192.168.2.9
```

![alt text](IMG/image-19.png)

El client troba nsl, l'àlies server i el nom de la IP 192.168.2.9.

```bash
nslookup google.com
nslookup -type=NS escolapia.cat
```

![alt text](IMG/image-20.png)

google.com funciona. escolapia.cat dona SERVFAIL pel mateix bloqueig de l'escola que al bloc 5.

```bash
dig nsl.serveis09.test
```

![alt text](IMG/image-20b.png)

Amb dig també surt la IP 192.168.2.9. Per tant el DNS funciona des d'un altre ordinador de la xarxa.

---

## Bloc 7. Comprovació final i errors

```bash
sudo named-checkconf
sudo named-checkzone serveis09.test /etc/bind/zones/db.serveis09.test
sudo named-checkzone 2.168.192.in-addr.arpa /etc/bind/zones/db.192.168.2
sudo systemctl status bind9
sudo journalctl -u named -n 8 --no-pager
```

![alt text](IMG/image-21.png)

Tot dona OK i el servei està en marxa. Al registre surt all zones loaded i running. També surt l'error de waytoit.test (connection refused).


## Ús d'IA

He utilitzat IA per arreglar errors
