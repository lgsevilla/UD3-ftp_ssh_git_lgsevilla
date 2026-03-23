#!/bin/bash
set -e

service ssh start
service proftpd start
apachectl -D FOREGROUND