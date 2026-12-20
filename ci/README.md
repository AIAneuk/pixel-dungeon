# Build helpers

`debug.keystore` signs **test builds only**, so a new test build can install
over the old one on your phone. It uses Android's standard public debug
password and is not secret. The real key for the Google Play release will be
made later and kept out of this repository.
