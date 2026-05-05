# DV Protocol

Open protocol contracts and specs for Apollo Digital Vinyl ownership.

## What This Repo Contains

- ERC-721 DV ownership contracts
- ERC-2981 royalty metadata
- Edition tracking
- Foundry tests and deployment scripts
- Protocol notes and future schema locations

## Setup

Install Foundry:

```sh
curl -L https://foundry.paradigm.xyz | bash
foundryup
```

Install dependencies:

```sh
forge install OpenZeppelin/openzeppelin-contracts@v5.0.2 --no-git --shallow
forge install foundry-rs/forge-std --no-git --shallow
```

Copy environment variables:

```sh
cp .env.example .env
```

## Build

```sh
forge build
```

## Test

```sh
forge test
```

## Deploy

Local Anvil:

```sh
anvil
forge script script/Deploy.s.sol --rpc-url http://127.0.0.1:8545 --broadcast
```

Arbitrum Sepolia:

```sh
forge script script/Deploy.s.sol \
  --rpc-url arbitrum_sepolia \
  --broadcast \
  --verify
```

Arbitrum mainnet:

```sh
forge script script/Deploy.s.sol \
  --rpc-url arbitrum \
  --broadcast \
  --verify
```

## Notes

ERC-2981 stores royalty information only. It does not enforce royalty payment.

PRE, keeper enforcement, payments, playback, storage upload, and encryption are out of scope for this contract phase.
