"""Create a lab-only TLS certificate. Never installs trust on the host or guest."""
from pathlib import Path
from datetime import datetime,timedelta,timezone
import secrets
import json
from cryptography import x509
from cryptography.hazmat.primitives import hashes,serialization
from cryptography.hazmat.primitives.asymmetric import rsa
from cryptography.hazmat.primitives.serialization import pkcs12
from cryptography.x509.oid import NameOID,ExtendedKeyUsageOID

root=Path(__file__).resolve().parents[2]
out=root/'dist/laboratorio-https'
if not out.is_dir():raise SystemExit('Create and restrict lab directory ACL first')
if any(out.iterdir()):raise SystemExit('Lab directory must be empty; never overwrite existing keys')
host='docs.anferalta.test'
key=rsa.generate_private_key(public_exponent=65537,key_size=3072)
name=x509.Name([x509.NameAttribute(NameOID.COMMON_NAME,host)])
now=datetime.now(timezone.utc)
cert=(x509.CertificateBuilder().subject_name(name).issuer_name(name)
 .public_key(key.public_key()).serial_number(x509.random_serial_number())
 .not_valid_before(now-timedelta(minutes=10)).not_valid_after(now+timedelta(days=30))
 .add_extension(x509.SubjectAlternativeName([x509.DNSName(host)]),False)
 .add_extension(x509.BasicConstraints(ca=False,path_length=None),True)
 .add_extension(x509.ExtendedKeyUsage([ExtendedKeyUsageOID.SERVER_AUTH]),False)
 .add_extension(x509.KeyUsage(digital_signature=True,content_commitment=False,key_encipherment=True,data_encipherment=False,key_agreement=False,key_cert_sign=False,crl_sign=False,encipher_only=False,decipher_only=False),True)
 .sign(key,hashes.SHA256()))
password=secrets.token_urlsafe(32)
(out/'docs.anferalta.test.cer').write_bytes(cert.public_bytes(serialization.Encoding.DER))
(out/'docs.anferalta.test.pfx').write_bytes(pkcs12.serialize_key_and_certificates(host.encode(),key,cert,None,serialization.BestAvailableEncryption(password.encode())))
(out/'pfx-password.txt').write_text(password,encoding='ascii')
fingerprint=cert.fingerprint(hashes.SHA256()).hex().upper()
metadata={'domain':host,'sha256_fingerprint':fingerprint,'valid_until_utc':cert.not_valid_after_utc.isoformat(),'self_signed':True,'certificate_authority':False,'trust_installed':False,'scope':'isolated lab VM only','installer_acceptance':'pending in guest'}
(out/'certificado-laboratorio.json').write_text(json.dumps(metadata,indent=2),encoding='utf-8')
print(json.dumps(metadata))
