# AA3 · Desplegament d'un servidor Linux DNS amb BIND9

**MP 0227 · Serveis de xarxa · 2n SMX · RA2**
**Alumne:** Biel Estruch Jimenez · 2n A · Domini assignat: `serveis09.test`

> La pràctica s'ha fet a la xarxa de casa (192.168.0.0/24). A classe s'aplica la mateixa configuració canviant només l'adreçament a 192.168.2.0/24 i afegint la part del company (bloc 4).

## Dades del laboratori

| Marcador | Significat | Valor |
|---|---|---|
| `XX` | Codi del domini | `09` → `serveis09.test` |
| `C` | Tercer octet de la xarxa | `0` (casa) · `2` a classe (2n A) |
| `X` | Últim octet del servidor | `24` |
| `Y` | Últim octet del client (Windows físic) | `10` |
| `G` | Últim octet de la passarel·la | `1` |
| Interfície | `ip -br link` | `enp0s3` |

| Equip | Nom | IP |
|---|---|---|
| Servidor Ubuntu Server 24.04.5 (BIND 9.18) | nsl.serveis09.test | 192.168.0.24/24 |
| Client (Windows físic) | client.serveis09.test | 192.168.0.10 |
| Passarel·la | gw.serveis09.test | 192.168.0.1 |

---

# Bloc 0. Entorn i màquines virtuals

He creat una màquina virtual nova anomenada **AA3-DNS-Server** a VirtualBox:

- Ubuntu Server 24.04.5 LTS (ISO `ubuntu-24.04.5-live-server-amd64.iso`)
- 4 GB de RAM, 2 vCPU i disc dinàmic de 25 GB
- Adaptador 1 en **Adaptador pont** connectat a la targeta física de l'ordinador (Realtek PCIe GbE)
- Teclat en espanyol, usuari `biel` i OpenSSH instal·lat

El mode Pont fa que la VM estigui al mateix segment de xarxa que la resta d'equips, com si fos un ordinador més de la xarxa.

---

# Bloc 1. Preparar Ubuntu Server

## 1.1 Nom del servidor i interfícies

```bash
sudo hostnamectl set-hostname nsl
sudo nano /etc/hosts      # 127.0.1.1 nsl.serveis09.test nsl
hostname
hostname -f
ip -br address
ip route
```

![alt text](IMG/image-2.png)

`hostname` mostra `nsl` i `hostname -f` mostra el nom complet `nsl.serveis09.test`. La interfície de xarxa de la VM es diu `enp0s3`, té l'adreça 192.168.0.24/24 i la ruta per defecte surt per la passarel·la 192.168.0.1.

## 1.2 IP estàtica amb Netplan

He editat el fitxer `/etc/netplan/50-cloud-init.yaml` amb `sudo nano` per posar la IP estàtica, la passarel·la i els DNS, i l'he aplicat amb `netplan apply`:

![alt text](IMG/image-3.png)

```bash
ip -br -4 addr
ip -4 route
ip -4 route get 8.8.8.8
```

![alt text](IMG/image-4.png)

Ara la interfície té l'adreça estàtica 192.168.0.24/24 i la ruta per defecte és `proto static` per la passarel·la 192.168.0.1. La ruta cap a 8.8.8.8 surt per `enp0s3`.

---

# Bloc 2. Instal·lar i protegir BIND9

## 2.1 Instal·lació

```bash
sudo apt update
sudo apt install bind9 bind9-utils dnsutils
named -v
systemctl is-active named
```

![alt text](IMG/image-5.png)

Els paquets `bind9`, `bind9-utils` i `dnsutils` queden instal·lats (BIND 9.18.39) i el servei `named` està `active`.

## 2.2 Recursió limitada i reenviador absolut

Fitxer `/etc/bind/named.conf.options`:

![alt text](IMG/image-6.png)

L'ACL `xarxa_local` fa que només el mateix servidor (127.0.0.1) i els equips de la xarxa 192.168.0.0/24 puguin fer consultes i recursió. Amb `forwarders { 8.8.8.8; }` i `forward only;` totes les consultes de dominis externs s'envien a 8.8.8.8 en lloc de fer la cerca des dels servidors arrel. `allow-transfer { none; };` bloqueja les transferències de zona per defecte.

## CAPTURA 1 — Identitat, xarxa i reenviament absolut

```bash
sudo named-checkconf
sudo systemctl restart bind9
sudo systemctl status bind9
```

![alt text](IMG/image-7.png)

`named-checkconf` no mostra cap error, el servei està `active (running)`, el nom complet és `nsl.serveis09.test` i la IP 192.168.0.24/24.

```bash
dig @127.0.0.1 google.com A
```

![alt text](IMG/image-7b.png)

La consulta s'ha fet al BIND local (`SERVER: 127.0.0.1#53`) i ha retornat `status: NOERROR` amb l'adreça de google.com a la secció ANSWER, per tant el reenviador absolut funciona.

## DNS del servidor apuntant a ell mateix

Un cop BIND funciona, he tornat a editar el Netplan amb `sudo nano /etc/netplan/50-cloud-init.yaml` i he canviat els `nameservers` per `192.168.0.24`, perquè el servidor faci servir el seu propi BIND:

![alt text](IMG/image-3a.png)

Després he aplicat el canvi amb `sudo netplan apply` i ho he comprovat amb `resolvectl`:

![alt text](IMG/image-8.png)

Ara el resolutor d'Ubuntu utilitza 192.168.0.24 i `resolvectl query google.com` resol correctament a través del BIND. El reenviador 8.8.8.8 continua configurat a `named.conf.options`, que és independent de Netplan.

---

# Bloc 3. Zones directa i inversa

## 3.1 Declaració de les zones

```bash
sudo mkdir -p /etc/bind/zones
sudo nano /etc/bind/named.conf.local
```

![alt text](IMG/image-22.png)

He declarat la zona directa `serveis09.test` i la zona inversa `0.168.192.in-addr.arpa` com a `primary`. La zona inversa es forma invertint els tres primers octets de la xarxa 192.168.0.0/24. De moment `allow-transfer` està a `none;` perquè a casa no hi ha secundari; a classe s'hi posa la IP del secundari del company. Al mateix fitxer també hi ha el reenviador condicional del bloc 5.

## 3.2 Fitxer de zona directa

Fitxer `/etc/bind/zones/db.serveis09.test`:

![alt text](IMG/image-9.png)

La zona directa té el registre SOA (serial 2026121701), el NS `nsl.serveis09.test.`, els registres A de `nsl`, `gw` i `client`, i l'àlies `server` (CNAME) que apunta a `nsl`. Els FQDN acaben amb punt perquè són noms absoluts.

## 3.3 Fitxer de zona inversa

Fitxer `/etc/bind/zones/db.192.168.0`:

![alt text](IMG/image-9b.png)

La zona inversa té els PTR de les tres adreces. Al camp PTR només hi va l'últim octet (24, 1 i 10).

## 3.4 Validació i proves

```bash
sudo named-checkconf
sudo named-checkzone serveis09.test /etc/bind/zones/db.serveis09.test
sudo named-checkzone 0.168.192.in-addr.arpa /etc/bind/zones/db.192.168.0
sudo named-checkconf -z
```

## CAPTURA 2 — Zones directa i inversa

Validacions:

![alt text](IMG/image-10.png)

`named-checkzone` retorna `OK` per a les dues zones i `named-checkconf -z` mostra que es carreguen amb el serial 2026121701.

Consultes de la zona directa (inclòs l'àlies `server`):

```bash
dig @192.168.0.24 nsl.serveis09.test A
dig @192.168.0.24 server.serveis09.test A
dig @192.168.0.24 gw.serveis09.test A
dig @192.168.0.24 client.serveis09.test A
```

![alt text](IMG/image-11.png)

Tots els noms resolen a la seva IP i la resposta porta la marca `aa` (autoritativa). `server.serveis09.test` és un CNAME que apunta a `nsl.serveis09.test` (192.168.0.24).

Consultes inverses i SOA:

```bash
dig @192.168.0.24 -x 192.168.0.24
dig @192.168.0.24 -x 192.168.0.10
dig @192.168.0.24 -x 192.168.0.1
dig @192.168.0.24 serveis09.test SOA +norecurse
```

![alt text](IMG/image-12.png)

Les consultes `-x` retornen el FQDN correcte de cada IP. El SOA de `serveis09.test` apareix a la secció ANSWER amb `status: NOERROR` i la marca `aa`, que confirma que el meu servidor és autoritatiu de la zona.

---

# Bloc 4. Zona secundària i transferències

Aquesta part necessita el servidor del company i el primari de `waytoit.test`, per tant es fa a classe. La configuració que s'hi afegirà és:

```
zone "waytoit.test" {
    type secondary;
    file "/var/cache/bind/db.waytoit.test";
    primaries { IP_DEL_SERVIDOR_PRIMARI; };
};
```

I a les meves zones primàries, `allow-transfer { IP_SECUNDARI_DEL_COMPANY; };` en lloc de `none;`.

<!-- A classe: afegir aquí les captures (IMG/image-13.png, IMG/image-14.png i IMG/image-15.png) amb rndc refresh, els SOA i els serials del primari i el secundari. -->

---

# Bloc 5. Reenviador condicional

Afegit a `/etc/bind/named.conf.local`:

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

`named-checkconf` no mostra cap error.

```bash
dig @192.168.0.24 escolapia.cat NS
```

![alt text](IMG/image-16b.png)

La consulta retorna `status: NOERROR` amb els dos servidors de noms del domini: `dns1.nominalia.com` i `dns2.nominalia.com`. Les consultes d'`escolapia.cat` no van al reenviador general 8.8.8.8, sinó directament al servidor 81.88.57.102.

```
nslookup -type=NS escolapia.cat 192.168.0.24
```

![alt text](IMG/image-17.png)

Amb `nslookup` s'obté el mateix resultat. La resposta surt com a *Non-authoritative answer* perquè el meu servidor no és autoritatiu d'`escolapia.cat`: només reenvia la consulta.

---

# Bloc 6. Client

El client és l'ordinador Windows físic (192.168.0.10), que és a la mateixa xarxa que el servidor.

```powershell
nslookup nsl.serveis09.test 192.168.0.24
nslookup server.serveis09.test 192.168.0.24
nslookup 192.168.0.24 192.168.0.24
nslookup google.com 192.168.0.24
nslookup -type=NS escolapia.cat 192.168.0.24
```

<!-- Afegir aquí la captura de PowerShell (IMG/image-19.png) -->

---

# Bloc 7. Validació i diagnosi d'errors

```bash
sudo named-checkconf
sudo named-checkzone serveis09.test /etc/bind/zones/db.serveis09.test
sudo named-checkzone 0.168.192.in-addr.arpa /etc/bind/zones/db.192.168.0
sudo systemctl status bind9
sudo journalctl -u named -n 12 --no-pager
```

![alt text](IMG/image-21.png)

La configuració i les dues zones són correctes, el servei està `active (running)` i al registre de `named` es veu com carrega totes les zones (`serveis09.test` i `0.168.192.in-addr.arpa` amb el serial 2026121701) i acaba amb `all zones loaded` i `running`.

## Incidències trobades

| Símptoma | Causa | Solució |
|---|---|---|
| La VM antiga d'Ubuntu Server es quedava amb la pantalla en negre i no arrencava | Màquina virtual malmesa | He creat una VM nova (AA3-DNS-Server) i hi he instal·lat Ubuntu Server des de zero |
| La VM antiga tenia l'adaptador en NAT | Configuració de xarxa incorrecta per a la pràctica | A la VM nova he posat l'adaptador en mode Pont |
| Després de canviar a IP estàtica, cloud-init podria tornar a posar DHCP en reiniciar | Ubuntu Server genera la xarxa amb cloud-init | He desactivat la xarxa de cloud-init (`/etc/cloud/cloud.cfg.d/99-disable-network-config.cfg`) |

---

# Conclusió

He configurat un servidor Ubuntu amb BIND9 que resol dominis externs amb un reenviador absolut (8.8.8.8), limita les consultes i la recursió a la xarxa local, és primari de la zona directa `serveis09.test` i de la zona inversa `0.168.192.in-addr.arpa`, i reenvia les consultes d'`escolapia.cat` al servidor 81.88.57.102. Totes les validacions (`named-checkconf`, `named-checkzone`) són correctes i les consultes retornen respostes autoritatives (`aa`). Queda pendent fer a classe la zona secundària i la transferència amb el company.

# Fonts

- Guia de la pràctica: https://github.com/martizamoramerino/0227_ServeisEnXarxa/blob/main/RA02/Practiques_i_Examen/04_DNS_Bind_Linux.md
- Guia d'incidències: https://github.com/martizamoramerino/0227_ServeisEnXarxa/blob/main/RA02/Practiques_i_Examen/04_Guia_incidencies_DNS_BIND9.md
- Presentació UD3.AA3. Servidor Linux DNS BIND

# Ús d'IA

He utilitzat IA (Claude) per crear la màquina virtual, preparar i executar la configuració de BIND9, fer les captures i redactar aquesta memòria.

