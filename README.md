# Petdex Swift

A lightweight Swift Package for the public Petdex API.

## Install

Add this repository in Swift Package Manager, then:

```swift
import Petdex
```

## Example

```swift
let client = PetdexClient()
let pets = try await client.searchPets(query: "otter")
```

## Includes

- `PetdexClient`
- typed Petdex models
- SwiftPM tests
- an iOS example app in `/examples`

## Credit

Original Petdex creator and npm package author: [Railly Hugo](https://x.com/RaillyHugo) | [GitHub Sponsor](https://github.com/sponsors/Railly)

This Swift package and iOS example are by Ranga Reddy.
