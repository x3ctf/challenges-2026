package // :3c
main

// stolen from https://go.dev/src/crypto/tls/generate_cert.go

import (
	"crypto/ed25519"
	"crypto/rand"
	"crypto/x509"
	"crypto/x509/pkix"
	"encoding/pem"
	"math/big"
	"net"
	"os"
	"time"
)

const (
	CERTFILE = "cert.pem"
	KEYFILE  = "key.pem"
)

func genCerts(hosts []string) {
	isCA := false
	validFor := 365 * 24 * time.Hour

	pub, priv, err := ed25519.GenerateKey(rand.Reader)
	check(err)

	keyUsage := x509.KeyUsageDigitalSignature

	notBefore := time.Now()

	notAfter := notBefore.Add(validFor)

	serialNumberLimit := new(big.Int).Lsh(big.NewInt(1), 128)
	serialNumber := check1(rand.Int(rand.Reader, serialNumberLimit))
	template := x509.Certificate{
		SerialNumber: serialNumber,
		Subject: pkix.Name{
			Organization: []string{"x3ctf"},
		},
		NotBefore: notBefore,
		NotAfter:  notAfter,

		KeyUsage:              keyUsage,
		ExtKeyUsage:           []x509.ExtKeyUsage{x509.ExtKeyUsageServerAuth},
		BasicConstraintsValid: true,
	}

	for _, h := range hosts {
		if ip := net.ParseIP(h); ip != nil {
			template.IPAddresses = append(template.IPAddresses, ip)
		} else {
			template.DNSNames = append(template.DNSNames, h)
		}
	}

	if isCA {
		template.IsCA = true
		template.KeyUsage |= x509.KeyUsageCertSign
	}

	derBytes := check1(x509.CreateCertificate(rand.Reader, &template, &template, pub, priv))
	certOut := check1(os.Create(CERTFILE))
	check(pem.Encode(certOut, &pem.Block{Type: "CERTIFICATE", Bytes: derBytes}))
	check(certOut.Close())

	privBytes := check1(x509.MarshalPKCS8PrivateKey(priv))
	keyOut := check1(os.OpenFile(KEYFILE, os.O_WRONLY|os.O_CREATE|os.O_TRUNC, 0o600))
	check(pem.Encode(keyOut, &pem.Block{Type: "PRIVATE KEY", Bytes: privBytes}))
	check(keyOut.Close())
}
