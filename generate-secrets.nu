#!/usr/bin/env nu
let rawKeys = docker run solidtime/solidtime:latest php artisan self-host:generate-keys
let keys = $rawKeys | lines | parse -r '^(?<key>\w+)="(?<value>.*)"$' | update value { str replace -a '\n' (char nl) } | transpose -r -d

let values = {
    solidtime: {
        config: {
            appKey: $keys.APP_KEY
            passport: {
                privateKey: $keys.PASSPORT_PRIVATE_KEY
                publicKey: $keys.PASSPORT_PUBLIC_KEY
            }
        }
    }
}

$values | to yaml
