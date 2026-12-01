# Estruch Biel – Ubuntu Server


**Com heu configurat els dos adaptadors a VirtualBox.**


![imatge-01.png](imatges/imatge-01.png)

he entrat a paràmetres, xarxa y he entrar a adptador dos y he seleccionat adaptador intern  

**Quina funció té cadascun.**

Nat: Permet que la màquina virtual tingui Internet utilitzant la connexió del teu  
ordinador  
Xarxa interna: Només connecta les màquines virtuals entre elles  

**Quines adreces MAC tenen.**

Adreça Mac Nat: 0800270331C5  

![imatge-02.png](imatges/imatge-02.png)

Adreça Mac Xarxa interna: 080027320F15  

![imatge-03.png](imatges/imatge-03.png)


**Quines interfícies ha detectat Ubuntu.**


![imatge-04.png](imatges/imatge-04.png)

lo  
enp0s3  
enp0s8  

**Com heu relacionat cada interfície amb el seu adaptador mitjançant la MAC.**

Ho he fet comparant la MAC de ip a amb la de VirtualBox. Així he vist que enp0s3 és el  
NAT i enp0s8 és la Xarxa interna.  

**Quin fitxer de configuració existeix realment dins de /etc/netplan.**


![imatge-05.png](imatges/imatge-05.png)

50-cloud-init.yaml  

**Quina configuració heu aplicat.**

he puesto sudo nano /etc/netplan/50-cloud-init.yaml para entrar  

![imatge-06.png](imatges/imatge-06.png)

y control x para salir  

![imatge-07.png](imatges/imatge-07.png)

sudo netplan apply para aplicar la configuración  

![imatge-08.png](imatges/imatge-08.png)

y aqui podeu veure que funciona  

![imatge-09.png](imatges/imatge-09.png)


## 6. Comprovacions finals


**whoami**


![imatge-10.png](imatges/imatge-10.png)

Mostra l'usuari amb el qual has iniciat sessió.  

**sudo whoami**


![imatge-11.png](imatges/imatge-11.png)

comprova que amb sudo ets l’usuari root  

**hostname**


![imatge-12.png](imatges/imatge-12.png)

Mostra el nom del servidor  

**hostname -f**


![imatge-13.png](imatges/imatge-13.png)

Mostra el nom complet del servidor  

**ip -br link**


![imatge-14.png](imatges/imatge-14.png)

Mostra les interfícies de xarxa i si estan actives o no.  

**ip -br a**


![imatge-15.png](imatges/imatge-15.png)

Mostra les interfícies amb les seves adreces IP  

**ip route**


![imatge-16.png](imatges/imatge-16.png)

Mostra les rutes de la xarxa i la ruta per defecte.  

**sudo netplan status --all**


![imatge-17.png](imatges/imatge-17.png)

Mostra l'estat de la configuració de Netplan.  

**resolvectl status**


![imatge-18.png](imatges/imatge-18.png)

Mostra la configuració del DNS.  

**timedatectl**


![imatge-19.png](imatges/imatge-19.png)

Mostra la data, l'hora i la zona horària.  

**sudo ss -ltnp**


![imatge-20.png](imatges/imatge-20.png)

Mostra els ports oberts i els serveis que els utilitzen.  
Podeu completar les comprovacions amb:  

![imatge-21.png](imatges/imatge-21.png)

Les comprovacions s’han de repetir després de reiniciar el servidor per demostrar que la  
configuració és persistent.  
Incloeu una captura posterior al reinici on es puguin observar les adreces IP, les rutes i el  
nom del servidor.  

![imatge-22.png](imatges/imatge-22.png)


## 7. Instantània i creació de l’OVA

Quan la màquina estigui instal·lada, actualitzada i validada, creeu una instantània amb  
un nom identificable, per exemple: 00_BASE_UBUNTU_SERVER_24_04  
1. Comproveu que el sistema estigui actualitzat.  
2. Reinicieu si existeix alguna actualització pendent del nucli.  
3. Repetiu les comprovacions finals.  
4. Apagueu correctament el servidor.  
5. Comproveu que la ISO d’instal·lació no estigui muntada.  
6. Confirmeu que la màquina estigui apagada i no en estat desat.  

![imatge-23.png](imatges/imatge-23.png)

Expliqueu breument:  

**Què és una instantània.**

és una còpia de l'estat d'una màquina virtual en un moment determinat.  

**Per a què pot servir.**

Serveix per tornar la màquina virtual a un estat anterior si fem algun canvi i  
alguna cosa deixa de funcionar  

**Per què no substitueix una còpia exportada de la màquina.**

No substitueix una còpia exportada perquè, si es perd la màquina original, també es  
poden perdre les instantànies.  
1. Comproveu que el sistema estigui actualitzat.  

![imatge-24.png](imatges/imatge-24.png)

2. Reinicieu si existeix alguna actualització pendent del nucli.  
He utilitzat sudo reboot  

![imatge-25.png](imatges/imatge-25.png)

3. Repetiu les comprovacions finals.  

![imatge-26.png](imatges/imatge-26.png)

4. Apagueu correctament el servidor.  
He utilitzat sudo poweroff per apagar el servidor  
5. Comproveu que la ISO d’instal·lació no estigui muntada.  

![imatge-27.png](imatges/imatge-27.png)

6. Confirmeu que la màquina estigui apagada i no en estat desat.  

![imatge-28.png](imatges/imatge-28.png)

Exporteu la màquina en format OVA i indiqueu:  

**Nom assignat al fitxer.**


**Format d’exportació utilitzat.**


**Ubicació on s’ha desat.**


**Mida aproximada del fitxer.**


**Data de creació.**


![imatge-29.png](imatges/imatge-29.png)


![imatge-30.png](imatges/imatge-30.png)


## 8. Importació i validació de l’OVA


**Assigneu un nom diferent a la còpia.**


**Genereu adreces MAC noves per a tots els adaptadors.**


**Mantingueu apagada la màquina original.**


**Reviseu que l’Adaptador 1 continuï en NAT.**


**Reviseu que l’Adaptador 2 continuï connectat a SMX-LAB.**


![imatge-31.png](imatges/imatge-31.png)


![imatge-32.png](imatges/imatge-32.png)


![imatge-33.png](imatges/imatge-33.png)

hostname  

![imatge-34.png](imatges/imatge-34.png)

ip -br link  

![imatge-35.png](imatges/imatge-35.png)

ip -br a  

![imatge-36.png](imatges/imatge-36.png)

ip route  

![imatge-37.png](imatges/imatge-37.png)

resolvectl status  

![imatge-38.png](imatges/imatge-38.png)

timedatectl  

![imatge-39.png](imatges/imatge-39.png)

sudo ss -ltnp  

![imatge-40.png](imatges/imatge-40.png)

Expliqueu:  

**Si la màquina importada arrenca correctament.**

Sí, la màquina importada arrenca correctament i es pot utilitzar amb normalitat.  

**Si l’usuari pot iniciar sessió.**

Sí, l’usuari pot iniciar sessió correctament amb les seves credencials.  

**Si les MAC noves coincideixen amb les mostrades per VirtualBox.**

Sí, les adreces MAC mostrades a VirtualBox coincideixen amb les que apareixen amb ip -br  
link  

**Si la interfície NAT obté una adreça per DHCP.**

Sí, l’Adaptador 1 en NAT obté una adreça IP automàticament mitjançant DHCP.  

**Si la interfície interna manté la configuració prevista.**

Sí, l’Adaptador 2 continua connectat a SMX-LAB i manté la configuració prevista.  

**Si funcionen Internet, DNS, data i hora i OpenSSH.**

Sí, Internet i DNS funcionen correctament, la data i l’hora són correctes i el servei  
OpenSSH està actiu.  

**La configuració d’importació amb MAC noves.**


![imatge-41.png](imatges/imatge-41.png)


![imatge-42.png](imatges/imatge-42.png)


**La màquina original i la còpia importada amb noms diferents.**


![imatge-43.png](imatges/imatge-43.png)


**La validació final de la màquina importada.**


![imatge-44.png](imatges/imatge-44.png)


## 9. Incidències

Problema: Em va costar bastant posar correctament la configuració de la IP.  
Causa: Els espais del fitxer YAML havien d’estar ben posats. Si els espais o la indentació  
eren incorrectes, no funcionava.  
Què vaig comprovar: Vaig revisar la configuració de true, false i la IP.  
Com ho vaig resoldre: Vaig corregir els espais i la indentació del fitxer  
.  
Com ho vaig comprovar: Vaig aplicar la configuració amb sudo netplan apply i vaig  
comprovar la IP amb ip -br a.  

**Un error d’indentació al fitxer YAML.**


**L’obertura d’un fitxer inexistent a Nano.**


**Una interfície que no apareixia.**


**Una IP que no s’aplicava correctament.**


**La pèrdua de connexió després d’aplicar Netplan.**


**Un problema durant l’exportació o importació de l’OVA.**


**La generació incorrecta de les MAC de la còpia importada.**

Una IP que no s’aplicava correctament: Em va costar posar la configuració de la IP  
perquè els espais del fitxer YAML havien d’estar ben posats. Si els espais de true,  
false o de la IP no eren correctes, la configuració no funcionava. Ho vaig solucionar  
corregint la indentació i comprovant després la IP amb ip -br a.  
10. Conclusions  
Feu una breu reflexió final:  

**Quina part us ha resultat més fàcil?**

Crear la màquina virtual i comprovar les interfícies.  

**Quina part us ha costat més?**

Configurar la IP amb Netplan, sobretot pels espais del fitxer YAML.  

**Què heu necessitat recuperar del curs anterior?**

Les comandes bàsiques de Linux i xarxes.  

**Què heu après sobre les interfícies, les MAC i Netplan?**

He après a identificar les interfícies amb la MAC i a configurar la xarxa amb Netplan.  

**Per què és important validar la configuració després de reiniciar?**

Per comprovar que els canvis es mantenen i funcionen correctament.  

**Quina diferència hi ha entre una instantània i una OVA?**

Una instantània guarda un punt de la màquina per poder tornar enrere. Una OVA permet  
exportar i importar la màquina virtual.  

**Què considereu que hauríeu de repassar?**

Netplan i la configuració de xarxes.  

**Podríeu repetir el procés amb més autonomia?**

Sí, però encara necessitaria una mica d’ajuda amb la configuració de Netplan.  
