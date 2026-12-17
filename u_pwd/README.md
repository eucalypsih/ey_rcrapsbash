# 

Untuk mengetahui direktori tempat Anda berada saat ini di terminal Linux, gunakan perintah `pwd` (singkatan dari *Print Working Directory*).

### Cara Penggunaan Dasar

Cukup ketikkan `pwd` di terminal lalu tekan **Enter**:

```bash
pwd
```

Sistem akan menampilkan jalur lengkap (*full path*) dari direktori aktif Anda saat ini, misalnya `/home/user`.

### Opsi Tambahan dan Variabel Lingkungan

Jika Anda bekerja dengan tautan simbolik (*symbolic link*/symlink) atau menulis skrip Bash, Anda dapat menggunakan variasi berikut:

* **Melihat jalur fisik asli (`pwd -P`).** Menampilkan lokasi direktori fisik sebenarnya dengan mengabaikan tautan simbolik (*symlink*).
* **Melihat jalur logis (`pwd -L`).** Menampilkan jalur sesuai yang Anda lalui meskipun melalui *symlink* (ini adalah perilaku bawaan `pwd`).
* **Menggunakan variabel `\$PWD`.** Anda bisa mencetak isi variabel lingkungan dengan perintah `echo \(PWD` atau menyimpannya ke dalam variabel skrip menggunakan `dir=\)(pwd)`.

Apakah Anda sedang menyusun skrip Bash atau membutuhkan bantuan untuk navigasi dan mengelola isi direktori di Linux agar saya bisa memberikan contoh perintah yang sesuai?














<br>
