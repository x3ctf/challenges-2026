package // :3c

main

import (
	"context"
	"crypto/ecdsa"
	"crypto/ed25519"
	"crypto/elliptic"
	"fmt"
	"io"
	"log"
	"net"
	"net/http"
	"os"
	"os/signal"
	"strconv"
	"sync"
	"syscall"

	"github.com/smarty/cproxy/v2"
	"golang.org/x/crypto/ssh"
)

type readerWriter interface {
	io.Reader
	io.Writer
}

func mkHandler(ch http.HandlerFunc, allowedPort string) func(w http.ResponseWriter, r *http.Request) {
	return func(w http.ResponseWriter, r *http.Request) {
		if r.Method != http.MethodConnect {
			w.WriteHeader(http.StatusBadRequest)
			_, _ = w.Write([]byte("invalid method"))
			return
		}

		if r.URL.Host != "localhost"+allowedPort {
			w.WriteHeader(http.StatusBadRequest)
			_, _ = w.Write([]byte("invalid destination"))
			return
		}

		ch(w, r)
	}
}

func flagHandler(w http.ResponseWriter, r *http.Request) {
	if r.Method != http.MethodGet {
		w.WriteHeader(http.StatusBadRequest)
		_, _ = w.Write([]byte("invalid method"))
		return
	}

	if r.URL.Path != "/flag" {
		w.WriteHeader(http.StatusNotFound)
		_, _ = w.Write([]byte("404 not found"))
		return
	}

	flag := os.Getenv("FLAG")
	if flag == "" {
		flag = "x3c{placeholder}"
	}

	_, _ = w.Write([]byte(flag))
}

func sigHandler() context.Context {
	ctx, cancel := context.WithCancel(context.Background())

	go func() {
		ch := make(chan os.Signal, 1)
		signal.Notify(ch, syscall.SIGTERM, syscall.SIGINT)
		<-ch
		fmt.Println("exiting...")
		cancel()
		signal.Reset()
		// close(ch) (exiting anyway)
	}()

	return ctx
}

func httpServer(ctx context.Context, addr, allowedPort string) {
	handler := http.HandlerFunc(cproxy.New().ServeHTTP)
	handler = mkHandler(handler, allowedPort)
	server := &http.Server{
		Addr:    addr,
		Handler: handler,
	}

	go func() {
		<-ctx.Done()
		_ = server.Close()
	}()

	_ = server.ListenAndServe()
	//genCerts([]string{"challenge"})
	// _ = server.ListenAndServeTLS(CERTFILE, KEYFILE)
}

func sshServer(ctx context.Context, listenAddr, destAddr string) {
	ecdsaSigner := check1(ssh.NewSignerFromKey(check1(ecdsa.GenerateKey(elliptic.P256(), nil))))

	_, ed25519Key, err := ed25519.GenerateKey(nil)
	check(err)
	ed25519Signer := check1(ssh.NewSignerFromKey(ed25519Key))

	config := &ssh.ServerConfig{
		NoClientAuth:  true,
		ServerVersion: "SSH-2.0-x3ctf",
	}
	config.AddHostKey(ecdsaSigner)
	config.AddHostKey(ed25519Signer)

	socket := check1(net.Listen("tcp", listenAddr))

	go func() {
		<-ctx.Done()
		_ = socket.Close()
	}()

	for {
		conn, err := socket.Accept()
		if err != nil {
			break
		}

		go sshHandleConn(conn, config, destAddr)
	}
}

func sshHandleConn(conn net.Conn, config *ssh.ServerConfig, destPort string) {
	sshConn, chans, reqs, err := ssh.NewServerConn(conn, config)
	if err != nil {
		_ = conn.Close()
		return
	}

	defer sshConn.Close()

	go ssh.DiscardRequests(reqs)

	for newChannel := range chans {
		go sshHandleChannel(newChannel, destPort)
	}
}

func sshHandleChannel(newChannel ssh.NewChannel, destPort string) {
	if newChannel.ChannelType() != "http" {
		_ = newChannel.Reject(ssh.UnknownChannelType, "please use http")
		return
	}

	channel, requests, err := newChannel.Accept()
	if err != nil {
		return
	}
	defer channel.Close()

	go func() {
		for req := range requests {
			req.Reply(req.Type == "http", nil)
		}
	}()

	destConn, err := net.Dial("tcp", "localhost"+destPort)
	if err != nil {
		return
	}
	defer destConn.Close()

	bridgeConns(channel, destConn)
}

func bridgeConns(a, b readerWriter) {
	var wg sync.WaitGroup
	wg.Go(func() { _, _ = io.Copy(a, b) })
	wg.Go(func() { _, _ = io.Copy(b, a) })
	wg.Wait()
}

func flagServer(ctx context.Context, addr string) {
	server := &http.Server{
		Addr:    addr,
		Handler: http.HandlerFunc(flagHandler),
	}

	go func() {
		<-ctx.Done()
		_ = server.Close()
	}()

	_ = server.ListenAndServe()
}

func main() {
	ctx := sigHandler()

	var wg sync.WaitGroup
	proxyPort := ":" + strconv.Itoa(8080)
	sshPort := ":" + strconv.Itoa(8022)
	flagPort := ":" + strconv.Itoa(1337)
	wg.Go(func() { httpServer(ctx, proxyPort, sshPort) })
	wg.Go(func() { sshServer(ctx, sshPort, flagPort) })
	wg.Go(func() { flagServer(ctx, flagPort) })

	fmt.Println("started")
	wg.Wait()
}

func check(err error) {
	if err != nil {
		log.Panic(err)
	}
}

func check1[T any](arg1 T, err error) T {
	check(err)
	return arg1
}
