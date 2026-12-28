// /mbs-paquet : le service fabrique son propre installateur à partir des fichiers qui tournent.
// Aucune variable d'environnement ni mot de passe n'est inclus.
const fs = require('fs'), path = require('path'), zlib = require('zlib');

function entree(nom, data) {
    if (Buffer.byteLength(nom) > 100) throw new Error('Nom de fichier trop long : ' + nom);
    const h = Buffer.alloc(512);
    h.write(nom, 0);
    h.write('0000644\0', 100); h.write('0000000\0', 108); h.write('0000000\0', 116);
    h.write(data.length.toString(8).padStart(11, '0') + '\0', 124);
    h.write(Math.floor(Date.now() / 1000).toString(8).padStart(11, '0') + '\0', 136);
    h.write('        ', 148); h.write('0', 156); h.write('ustar\0' + '00', 257);
    h.write(h.reduce((s, o) => s + o, 0).toString(8).padStart(6, '0') + '\0 ', 148);
    return Buffer.concat([h, data, Buffer.alloc((512 - data.length % 512) % 512)]);
}

module.exports = function (app) {
    app.get('/mbs-paquet', function (req, res) {
        try {
            const ici = (f) => path.join(__dirname, f);
            const start = fs.existsSync('/usr/local/bin/start.sh') ? '/usr/local/bin/start.sh' : ici('../start.sh');
            const docker = fs.existsSync(ici('Dockerfile')) ? ici('Dockerfile') : ici('../Dockerfile');
            const fichiers = [['Dockerfile', docker], ['start.sh', start]].concat(
                fs.readFileSync(ici('.fichiers'), 'utf8').split('\n')
                    .filter((f) => f && f !== 'Dockerfile' && f !== 'package-lock.json')
                    .map((f) => ['proxy/' + f, ici(f)]));
            const tar = Buffer.concat(fichiers.map(([n, f]) => entree(n, fs.readFileSync(f))).concat(Buffer.alloc(1024)));
            const b64 = zlib.gzipSync(tar).toString('base64').replace(/.{76}/g, '$&\n');
            res.setHeader('Content-Type', 'application/octet-stream');
            res.setHeader('Content-Disposition', 'attachment; filename="installer-secours-m3u.run"');
            res.setHeader('Cache-Control', 'no-store');
            res.send(Buffer.from(fs.readFileSync(ici('installateur.sh'), 'utf8') + b64 + '\n'));
        } catch (e) {
            res.status(500).send('Paquet impossible : ' + e.message);
        }
    });
};
