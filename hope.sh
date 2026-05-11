WS=/workspaces/copy-fail-challenge-B
cd $WS/kernel/busybox

# defconfig directo, sin pipe
make defconfig

# Static + deshabilitar TC
sed -i 's/# CONFIG_STATIC is not set/CONFIG_STATIC=y/' .config
sed -i 's/^CONFIG_TC=y/CONFIG_TC=n/' .config

# Compilar
make -j$(nproc) 2>&1 | tail -3
file busybox    # debe decir "statically linked"

# Instalar
rm -rf $WS/kernel/initramfs
mkdir -p $WS/kernel/initramfs
make CONFIG_PREFIX=$WS/kernel/initramfs install

# Estructura mínima
cd $WS/kernel/initramfs
mkdir -p proc sys dev tmp etc home/student run
cat > etc/passwd << 'EOF'
root:x:0:0:root:/root:/bin/sh
student:x:1001:1001::/home/student:/bin/sh
EOF
cat > etc/group << 'EOF'
root:x:0:
student:x:1001:
EOF

# Init
cat > init << 'EOF'
#!/bin/sh
mount -t proc none /proc
mount -t sysfs none /sys
mount -t devtmpfs none /dev 2>/dev/null || /bin/busybox mdev -s
mount -t tmpfs none /tmp
/bin/busybox modprobe algif_aead 2>/dev/null || true
hostname "copy-fail-student-B"
echo "Kernel $(uname -r) listo"
exec /bin/su - student
EOF
chmod +x init

# Empaquetar
find . | cpio -o -H newc 2>/dev/null | gzip > $WS/kernel/build/initramfs.cpio.gz
ls -lh $WS/kernel/build/

# Arrancar
cd $WS && make qemu