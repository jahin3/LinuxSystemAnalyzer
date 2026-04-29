#!/bin/bash

############################################
# Linux System Analyzer - v4.0 (Dark Mode)
############################################

# Dark theme colors
BOLD="\e[1m"
GREEN="\e[92m"
RED="\e[91m"
BLUE="\e[94m"
CYAN="\e[96m"
MAGENTA="\e[95m"
GRAY="\e[90m"
NC="\e[0m"

OK="${GREEN}OK${NC}"
FAIL="${RED}FAIL${NC}"

# System basic info
HOSTNAME=$(hostname)
IP=$(hostname -I 2>/dev/null | awk '{print $1}')
SYSTEM=$(grep -w "NAME" /etc/os-release | cut -d= -f2 | tr -d '"')
UPTIME=$(uptime -p | sed 's/up //')

# CPU / MEMORY / DISK
CPU_CORES=$(nproc)
CPU_PERCENT=$(mpstat 1 1 | awk '/Average:/ {print 100-$NF"%"}')
LOAD=$(cat /proc/loadavg | awk '{print $1 " " $2 " " $3}')

MEM_TOTAL=$(free -m | awk 'NR==2 {print $2}')
MEM_USED=$(free -m | awk 'NR==2 {print $3}')

SWAP_TOTAL=$(free -m | awk '/^Swap/ {print $2}')
SWAP_USED=$(free -m | awk '/^Swap/ {print $3}')

DISK_USED=$(df -h / | awk 'NR==2 {print $3}')
DISK_TOTAL=$(df -h / | awk 'NR==2 {print $2}')

# Temperature
if command -v sensors >/dev/null; then
    TEMP=$(sensors | awk '/temp1/ {print $2}' | head -1)
else
    TEMP="Not supported"
fi

############################################
# Threshold Alerts
############################################
MAX_CPU=85
MAX_MEM=90

CPU_INT=${CPU_PERCENT%%%}   # remove %
MEM_INT=$((MEM_USED * 100 / MEM_TOTAL))

ALERT=false
if [ "$CPU_INT" -ge "$MAX_CPU" ]; then ALERT=true; fi
if [ "$MEM_INT" -ge "$MAX_MEM" ]; then ALERT=true; fi

############################################
# Service Status Function
############################################
service_status() {
    systemctl is-active --quiet "$1" 2>/dev/null
    [ $? -eq 0 ] && echo -e "$OK" || echo -e "$FAIL"
}

SSH_STATUS=$(service_status sshd)
FTP_STATUS=$(service_status vsftpd)
SAMBA_STATUS=$(service_status smbd)
NTP_STATUS=$(service_status chronyd)
SNMP_STATUS=$(service_status snmpd)

############################################
# Failed login monitoring (last 60 min)
############################################
FAILED_LOGINS=$(grep "Failed password" /var/log/auth.log 2>/dev/null | wc -l)

############################################
# DARK UI OUTPUT
############################################

clear
echo -e "${MAGENTA}▀▀▀▀▀▀▀▀▀▀ SYSTEM ANALYZER v4.0 ▀▀▀▀▀▀▀▀▀▀${NC}"

echo -e "${CYAN}➤ Host: ${BOLD}$HOSTNAME${NC}"
echo -e "${CYAN}➤ OS: ${BOLD}$SYSTEM${NC}"
echo -e "${CYAN}➤ IP: ${BOLD}$IP${NC}"
echo -e "${CYAN}➤ Uptime: ${BOLD}$UPTIME${NC}"
echo -e "${GRAY}────────────────────────────────────────────${NC}"

echo -e "${BLUE}CPU Usage: ${BOLD}$CPU_PERCENT${NC} (${CPU_CORES} cores)"
echo -e "${BLUE}Load Avg: ${BOLD}$LOAD${NC}"
echo -e "${BLUE}Temperature: ${BOLD}$TEMP${NC}"
echo -e "${GRAY}────────────────────────────────────────────${NC}"

echo -e "${GREEN}Memory: ${BOLD}$MEM_USED MB / $MEM_TOTAL MB (${MEM_INT}%)${NC}"
echo -e "${GREEN}Swap: ${BOLD}$SWAP_USED MB / $SWAP_TOTAL MB${NC}"
echo -e "${GRAY}────────────────────────────────────────────${NC}"

echo -e "${YELLOW}Disk (/): ${BOLD}$DISK_USED / $DISK_TOTAL${NC}"
echo -e "${GRAY}────────────────────────────────────────────${NC}"

echo -e "${MAGENTA}SSH: $SSH_STATUS"
echo -e "FTP: $FTP_STATUS"
echo -e "SAMBA: $SAMBA_STATUS"
echo -e "NTP: $NTP_STATUS"
echo -e "SNMP: $SNMP_STATUS${NC}"
echo -e "${GRAY}────────────────────────────────────────────${NC}"

echo -e "${RED}Failed Logins (last boot): ${BOLD}$FAILED_LOGINS${NC}"
echo -e "${MAGENTA}▀▀▀▀▀▀▀▀▀▀▀▀▀ END OF REPORT ▀▀▀▀▀▀▀▀▀▀▀▀▀${NC}"

############################################
# Alert Action
############################################
if [ "$ALERT" = true ]; then
    echo -e "${RED}[!!] High usage detected!${NC}"
fi

exit 0
