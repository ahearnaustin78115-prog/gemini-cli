# PHP exposure check

This bundle performs a non-invasive, unauthenticated review of a hostname:

- DNS resolution
- HTTPS connectivity, TLS metadata, and selected response headers
- HTTP status checks for a small list of commonly exposed PHP diagnostic or shell
  filenames

It does not send exploit payloads, attempt authentication, upload files, execute
commands, or modify the target.

## Usage

```bash
./check-php-exposure.sh mybusiness.gokinetic.com
```

The script writes a timestamped report directory containing `report.txt` and
`headers.txt`. Run it only against systems you own or are explicitly authorized
to assess.
