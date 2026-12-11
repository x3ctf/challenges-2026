# lisp

This challenge intends to introduce Clojure and Lisps in general to a beginner audience.

## Description

A simple Jetty web server serving a Clojure application. Basic web app features and a trace of vulnerability such as
mass assignment, broken access control and code injection can be recognized in their delicious Clojure-istic flavors.

## Solution

1. Abuse mass assignment in session by injecting an extra Clojure keyword to get admin privileges.
2. Utilize the #=() Clojure form to achieve arbitrary Clojure code execution.
3. Get a reverse shell or utilize the :site-name field to exfiltrate the flag.
