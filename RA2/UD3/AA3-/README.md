# AA3 · Desplegament d'un servidor Linux DNS amb BIND9

**MP 0227 · Serveis de xarxa · 2n SMX · RA2**
**Alumne:** Biel Estruch Jimenez

> ⚠️ **ABANS DE LLIURAR:** fes *Ctrl+H* a VS Code i substitueix tots els marcadors pels teus valors reals (taula de sota). Després esborra aquest avís.

## Dades del laboratori

| Marcador | Significat | Valor meu |
|---|---|---|
| `XX` | Codi del domini assignat pel docent | `XX` |
| `C` | Tercer octet (2n A = 2, 2n B = 4) | `C` |
| `X` | Últim octet de la IP del servidor Ubuntu | `X` |
| `Y` | Últim octet de la IP del Windows físic (→ client Zorin) | `Y` |
| `G` | Últim octet de la passarel·la del laboratori | `G` |
| `IP_SECUNDARI_AUTORITZAT` | IP del secundari del company | `IP_SECUNDARI_AUTORITZAT` |
| `IP_DEL_SERVIDOR_PRIMARI` | IP del primari de waytoit.test | `IP_DEL_SERVIDOR_PRIMARI` |
| `INTERFICIE_REAL` | Interfície de xarxa (`ip -br link`) | `enp0s3` |

Equips:

| Equip | Nom | IP |
|---|---|---|
| Servidor Ubuntu (BIND9) | nsl.serveisXX.test | 192.168.C.X/24 |
| Client Zorin OS | client.serveisXX.test | 192.168.C.Y/24 |
| Passarel·la | gw.serveisXX.test | 192.168.C.G |

---

# Bloc 0. Entorn i màquines virtuals

## Configuració dels adaptadors a VirtualBox (mode Pont)

Les dues màquines (Ubuntu Server i Zorin) tenen l'Adaptador 1 en **Adaptador pont** connectat a l'adaptador físic de l'ordinador.

![alt text](image.png)

![alt text](image-1.png)

He configurat les dues VM en mode Pont perquè estiguin al mateix segment de la xarxa del laboratori (192.168.C.0/24) que la resta d'equips de l'aula.

---

# Bloc 1. Preparar Ubuntu Server

## 1.1 Nom del servidor i interfícies

```bash
sudo hostnamectl set-hostname nsl
sudo nano /etc/hosts
```

Línia afegida a `/etc/hosts`:

```
127.0.1.1 nsl.serveisXX.test nsl
```

```bash
hostname
hostname -f
ip -br address
ip route
```

![alt text](image-2.png)

`hostname` mostra `nsl` i `hostname -f` mostra el nom complet `nsl.serveisXX.test`. La interfície de xarxa de la VM es diu `INTERFICIE_REAL`.

## 1.2 IP estàtica amb Netplan

```bash
ip -br link
ls -l /etc/netplan
sudo nano /etc/netplan/NOM_DEL_FITXER.yaml
```

Configuració inicial (abans de tenir BIND):

```yaml
network:
  version: 2
  renderer: networkd
  ethernets:
    INTERFICIE_REAL:
      dhcp4: false
      addresses:
        - 192.168.C.X/24
      routes:
        - to: default
          via: 192.168.C.G
      nameservers:
        addresses: [8.8.8.8, 8.8.4.4]
```

![alt text](image-3.png)

```bash
sudo netplan generate
sudo netplan try
ip -br -4 addr
ip -4 route
ip -4 route get 8.8.8.8
```

![alt text](image-4.png)

La interfície té l'adreça 192.168.C.X/24 i la ruta per defecte surt per la passarel·la 192.168.C.G.

---

# Bloc 2. Instal·lar i protegir BIND9

## 2.1 Instal·lació

```bash
sudo apt update
sudo apt install bind9 bind9-utils dnsutils
```

![alt text](image-5.png)

## 2.2 Recursió limitada i reenviador absolut

Fitxer `/etc/bind/named.conf.options`:

```
acl "xarxa_local" {
    127.0.0.1;
    192.168.C.0/24;
};

options {
    directory "/var/cache/bind";

    recursion yes;
    allow-query { xarxa_local; };
    allow-recursion { xarxa_local; };
    allow-transfer { none; };
    listen-on { 127.0.0.1; 192.168.C.X; };

    forwarders {
        8.8.8.8;
    };
    forward only;
};
```

![alt text](image-6.png)

L'ACL `xarxa_local` fa que només el mateix servidor i els equips de la xarxa 192.168.C.0/24 puguin fer consultes i recursió. Amb `forwarders` i `forward only;` totes les consultes de dominis externs s'envien a 8.8.8.8 en lloc de fer la cerca des dels servidors arrel. `allow-transfer { none; };` bloqueja les transferències de zona per defecte.

```bash
sudo named-checkconf
sudo systemctl restart bind9
sudo systemctl status bind9
dig @127.0.0.1 google.com A
```

## CAPTURA 1 — Identitat, xarxa i reenviament absolut

![alt text](image-7.png)

`named-checkconf` no mostra cap error i el servei `bind9` està `active (running)`. La consulta `dig @127.0.0.1 google.com A` s'ha fet al BIND local i ha retornat `status: NOERROR` amb una adreça a la secció ANSWER, per tant el reenviador absolut funciona.

## Canvi del DNS del servidor a la seva pròpia IP

Un cop BIND funciona, canvio al mateix YAML de Netplan els `nameservers`:

```yaml
      nameservers:
        addresses:
          - 192.168.C.X
```

```bash
sudo netplan try
resolvectl status
resolvectl query google.com
```

![alt text](image-8.png)

Ara el resolutor d'Ubuntu utilitza el seu propi BIND (192.168.C.X). El reenviador 8.8.8.8 continua configurat a `named.conf.options`, que és independent de Netplan.

---

# Bloc 3. Zones directa i inversa

## 3.1 Declaració de les zones

```bash
sudo mkdir -p /etc/bind/zones
sudo nano /etc/bind/named.conf.local
```

```
zone "serveisXX.test" {
    type primary;
    file "/etc/bind/zones/db.serveisXX.test";
    allow-transfer { IP_SECUNDARI_AUTORITZAT; };
    notify yes;
};

zone "C.168.192.in-addr.arpa" {
    type primary;
    file "/etc/bind/zones/db.192.168.C";
    allow-transfer { IP_SECUNDARI_AUTORITZAT; };
    notify yes;
};
```

La zona inversa de 192.168.C.0/24 es forma invertint els tres primers octets: `C.168.192.in-addr.arpa`. Només el secundari del company pot transferir les zones.

## 3.2 Zona directa — `/etc/bind/zones/db.serveisXX.test`

```
$TTL 604800
@   IN  SOA nsl.serveisXX.test. admin.serveisXX.test. (
        2026121701 ; serial
        3600       ; refresh
        900        ; retry
        2419200    ; expire
        86400 )    ; negative cache TTL

@       IN  NS      nsl.serveisXX.test.
nsl     IN  A       192.168.C.X
gw      IN  A       192.168.C.G
client  IN  A       192.168.C.Y
server  IN  CNAME   nsl.serveisXX.test.
```

## 3.3 Zona inversa — `/etc/bind/zones/db.192.168.C`

```
$TTL 604800
@   IN  SOA nsl.serveisXX.test. admin.serveisXX.test. (
        2026121701
        3600
        900
        2419200
        86400 )

@       IN  NS      nsl.serveisXX.test.
X       IN  PTR     nsl.serveisXX.test.
G       IN  PTR     gw.serveisXX.test.
Y       IN  PTR     client.serveisXX.test.
```

Al camp PTR només s'escriu l'últim octet de cada IP. Els FQDN acaben amb punt perquè són noms absoluts.

## 3.4 Validació i proves

```bash
sudo named-checkconf
sudo named-checkzone serveisXX.test /etc/bind/zones/db.serveisXX.test
sudo named-checkzone C.168.192.in-addr.arpa /etc/bind/zones/db.192.168.C
sudo named-checkconf -z
sudo systemctl restart bind9
```

```bash
dig @192.168.C.X nsl.serveisXX.test A
dig @192.168.C.X server.serveisXX.test A
dig @192.168.C.X gw.serveisXX.test A
dig @192.168.C.X client.serveisXX.test A
dig @192.168.C.X -x 192.168.C.X
dig @192.168.C.X -x 192.168.C.Y
dig @192.168.C.X serveisXX.test SOA +norecurse
```

## CAPTURA 2 — Zones directa i inversa

Fitxers de zona:

![alt text](image-9.png)

Validacions (`named-checkconf` i `named-checkzone` de les dues zones):

![alt text](image-10.png)

Consultes de la zona directa (inclòs l'àlies `server`):

![alt text](image-11.png)

Consultes inverses i SOA:

![alt text](image-12.png)

`named-checkzone` retorna `OK` i el serial carregat per a les dues zones. Els noms `nsl`, `gw` i `client` resolen a les seves IP, i `server` és un CNAME que apunta a `nsl.serveisXX.test`. Les consultes `-x` retornen el FQDN correcte, i el SOA apareix a ANSWER SECTION amb la marca `aa`, que confirma que el meu servidor és autoritatiu de la zona.

---

# Bloc 4. Zona secundària i transferències

## 4.1 El meu servidor com a secundari de waytoit.test

Afegit a `/etc/bind/named.conf.local`:

```
zone "waytoit.test" {
    type secondary;
    file "/var/cache/bind/db.waytoit.test";
    primaries { IP_DEL_SERVIDOR_PRIMARI; };
};
```

```bash
sudo named-checkconf -z && sudo rndc reload
ip -4 route get IP_DEL_SERVIDOR_PRIMARI
dig @IP_DEL_SERVIDOR_PRIMARI waytoit.test SOA +norecurse
sudo rndc refresh waytoit.test
sudo journalctl -u bind9 -n 50 --no-pager
dig @127.0.0.1 waytoit.test SOA +norecurse
ls -l /var/cache/bind/
```

![alt text](image-13.png)

![alt text](image-14.png)

**Primari:** IP_DEL_SERVIDOR_PRIMARI · **Secundari:** el meu servidor (192.168.C.X).
Serial al primari: `______` · Serial al meu secundari: `______`.
Els dos serials coincideixen i el meu servidor respon amb la marca `aa`, per tant la zona s'ha transferit correctament. La còpia es desa a `/var/cache/bind/db.waytoit.test` i no s'edita a mà.

## 4.2 Transferència de la meva zona al secundari del company

A les dues zones primàries tinc `allow-transfer { IP_SECUNDARI_AUTORITZAT; };` (mai `any`). El company configura `serveisXX.test` com a secundària al seu servidor.

```bash
dig @192.168.C.X serveisXX.test SOA +norecurse
dig @IP_SECUNDARI_AUTORITZAT serveisXX.test SOA +norecurse
dig @IP_SECUNDARI_AUTORITZAT serveisXX.test NS +norecurse
```

## CAPTURA 3 — Zona secundària i transferència

![alt text](image-15.png)

**Primari:** el meu servidor (192.168.C.X) · **Secundari:** servidor del company (IP_SECUNDARI_AUTORITZAT).
El secundari respon amb `aa` i amb el mateix serial que el meu primari (`______`), per tant té una còpia actualitzada de la meva zona.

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
dig @192.168.C.X escolapia.cat NS
```

```
nslookup
> server 192.168.C.X
> set type=NS
> escolapia.cat
> exit
```

![alt text](image-16.png)

![alt text](image-17.png)

Les consultes de `escolapia.cat` ja no van al reenviador general 8.8.8.8, sinó directament al servidor 81.88.57.102. Resultat observat: `__________________`.

---

# Bloc 6. Client Zorin OS

Configuració amb `nmtui` (IPv4 manual):

- Adreça: 192.168.C.Y/24
- Gateway: 192.168.C.G
- DNS: 192.168.C.X (només el servidor del laboratori)

```bash
nmcli device status
nmcli -f IP4.ADDRESS,IP4.GATEWAY,IP4.DNS device show INTERFICIE_REAL
resolvectl status
```

![alt text](image-18.png)

## CAPTURA 4 — Proves de resolució des del client

```bash
ip address
ip route
dig @192.168.C.X nsl.serveisXX.test A
dig @192.168.C.X -x 192.168.C.X
dig @192.168.C.X google.com A
dig @192.168.C.X escolapia.cat NS
dig nsl.serveisXX.test A
```

![alt text](image-19.png)

![alt text](image-20.png)

Des del client es resolen els noms de la zona pròpia, la resolució inversa del servidor, un domini extern (google.com, a través del reenviador absolut) i escolapia.cat (a través del reenviador condicional). L'última consulta, sense `@`, demostra que el resolutor habitual del client ja és el meu servidor BIND.

---

# Bloc 7. Validació i diagnosi d'errors

```bash
sudo named-checkconf
sudo named-checkzone serveisXX.test /etc/bind/zones/db.serveisXX.test
sudo named-checkzone C.168.192.in-addr.arpa /etc/bind/zones/db.192.168.C
sudo systemctl status bind9
sudo journalctl -u bind9 -n 50 --no-pager
```

![alt text](image-21.png)

## Incidències trobades

| Símptoma | Causa | Solució |
|---|---|---|
| _(omple amb els errors reals que t'hagin sortit)_ | | |
| | | |

Si no t'ha sortit cap error, explica igualment quines eines has fet servir per comprovar-ho (`named-checkconf`, `named-checkzone`, `systemctl status`, `journalctl`).

---

# Conclusió

He configurat un servidor Ubuntu amb BIND9 que resol dominis externs amb un reenviador absolut, limita les consultes a la xarxa del laboratori, és primari de les zones directa i inversa de `serveisXX.test`, és secundari de `waytoit.test`, reenvia `escolapia.cat` a un servidor concret i dona servei DNS al client Zorin.

# Fonts

- Guia de la pràctica: https://github.com/martizamoramerino/0227_ServeisEnXarxa/blob/main/RA02/Practiques_i_Examen/04_DNS_Bind_Linux.md
- Guia d'incidències: https://github.com/martizamoramerino/0227_ServeisEnXarxa/blob/main/RA02/Practiques_i_Examen/04_Guia_incidencies_DNS_BIND9.md
- Presentació UD3.AA3. Servidor Linux DNS BIND

# Ús d'IA

He utilitzat IA (Claude) per preparar l'estructura de la memòria i revisar els fitxers de configuració. Totes les comandes les he executat jo a les meves màquines virtuals i les captures i resultats són meus.
