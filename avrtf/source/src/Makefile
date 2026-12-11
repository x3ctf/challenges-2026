all:
	docker build -f build.Dockerfile --output ./build_artifacts .
	cp -r ./build_artifacts/site ../
	cp ./build_artifacts/flag.htpasswd ../
	cp ./build_artifacts/scrambled_password.py ../../solution/