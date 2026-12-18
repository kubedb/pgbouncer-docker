#!/bin/sh -e

echo "Starting runit..."
exec runsvdir -P /etc/service
