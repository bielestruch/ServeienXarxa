# Ubuntu 2.1


![imatge-01.png](imatges/imatge-01.png)


## 2. Objectiu

Expliqueu breument:  

**Què heu instal·lat.**

He instalat ubuntu 24.10.5-live-server  

**Per a què servirà aquest servidor.**

L'objectiu era aprendre a instal·lar i configurar un servidor Linux des de zero.  

**Quins coneixements del curs anterior heu recuperat..**

Del curs anterior he recuperat coneixements sobre l'ús de VirtualBox, la creació de  
màquines virtuals  

## 3. Creació de la màquina virtual

Indiqueu:  

**Programa de virtualització utilitzat.**

Oracle VirtualBox  

![imatge-02.png](imatges/imatge-02.png)


**Memòria RAM assignada.**


**Capacitat del disc virtual.**


![imatge-03.png](imatges/imatge-03.png)


![imatge-04.png](imatges/imatge-04.png)


**ISO utilitzada.**


**Configuració inicial de xarxa.**

Incloeu una captura de la configuració principal de la màquina virtual.  

## 4. Instal·lació i configuració

Resumiu les decisions més importants:  

**Idioma i distribució del teclat.**


![imatge-05.png](imatges/imatge-05.png)


![imatge-06.png](imatges/imatge-06.png)

Una vegada hem iniazitzat la maquina ens deixara escollir el idioma y el teclat  

**Configuració de xarxa.**


![imatge-07.png](imatges/imatge-07.png)


**Particionament del disc.**


![imatge-08.png](imatges/imatge-08.png)

he seleccionat la instalacio mitjana  

**Usuari creat.**


![imatge-09.png](imatges/imatge-09.png)

he posat com ha usuari y contraseña usuari  

**Nom assignat al servidor**


![imatge-10.png](imatges/imatge-10.png)

Aquest és el nom que li he assignat al servidor  

**Instal·lació d’OpenSSH.**


![imatge-11.png](imatges/imatge-11.png)

aquest servei permet la informació remota al servidor  
y he marcat l'opció d'instal·lar  

**Actualització del sistema.**


![imatge-12.png](imatges/imatge-12.png)

aqui he utilitzat sudo apt update && upgrade -y para actualizar el sistema  

**Configuració de la data i l’hora.**


![imatge-13.png](imatges/imatge-13.png)

sudo timedatectl set-ntp false para quitar la hora  
sudo timedatectl set-time para poner la hora  
timedatectl para ver la hora  

**Altres configuracions realitzades.**

○ Cambiar nom del servidor  

![imatge-14.png](imatges/imatge-14.png)

sudo hostanmectl set-hostame para cambiar el nombre del servidor  
hostanmectl -f para ver el nombre del servidor  
Les captures han d’anar acompanyades d’una explicació. No és suficient inserir una  
imatge sense indicar què mostra o què s’ha comprovat.  

## 5. Comprovacions finals

Mostreu i expliqueu el resultat de les ordres principals treballades:  
whoami  

![imatge-15.png](imatges/imatge-15.png)

sudo whoami  

![imatge-16.png](imatges/imatge-16.png)

hostname  

![imatge-17.png](imatges/imatge-17.png)

hostname -f  

![imatge-18.png](imatges/imatge-18.png)

ip -br a  

![imatge-19.png](imatges/imatge-19.png)

ip route  

![imatge-20.png](imatges/imatge-20.png)

resolvectl status  

![imatge-21.png](imatges/imatge-21.png)

timedatectl  

![imatge-22.png](imatges/imatge-22.png)

sudo ss -ltnp  

![imatge-23.png](imatges/imatge-23.png)


## 6. Incidències

Descriviu almenys una dificultat, error o dubte que hagi aparegut durant la pràctica.  
Indiqueu:  

**Quin problema heu observat.**

No he tingut problemas  

**Quina creieu que era la causa.**

ninguna perque no he tingut  

**Què heu comprovat.**


**Com l’heu resolt.**

no he tingut cap problema llavirs no el puc resoldre  

**Com heu verificat la solució.**

no he tingut cap problema  
Si no heu tingut cap error important, podeu explicar una comprovació o decisió que us  
hagi semblat especialment rellevant. No inventeu incidències.  

## 7. Conclusions

Feu una breu reflexió final:  

**Quina part us ha resultat més fàcil?**

la configuracio inicial i l'execució de les ordres al terminal.  

**Quina part us ha costat més?**

Cambia la hora  

**Què heu necessitat recuperar del curs anterior?**

res  

**Què considereu que hauríeu de repassar?**

res  

**Podríeu repetir el procés amb més autonomia?**

Sí, ara podria repetir la instal·lació i les comprovacions amb molta més  
autonomia.  
