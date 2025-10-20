# VendorStack

A decentralized vendor management and invoicing system built on the Stacks blockchain with automated purchase order matching and payment terms enforcement.

## Overview

VendorStack is a smart contract solution that streamlines vendor management, purchase order creation, invoice processing, and payment tracking. It enforces business rules on-chain, ensuring payment terms compliance and providing transparent audit trails for all vendor transactions.

## Features

### Vendor Management
- Vendor registration with unique identifiers
- Address-to-ID mapping for easy lookup
- Vendor activation/deactivation controls
- Contact information storage (name, email)
- Creation timestamp tracking

### Purchase Order System
- Create purchase orders with detailed specifications
- Approve or cancel purchase orders
- Payment terms enforcement (configurable days)
- Amount and description tracking
- Status management (pending, approved, cancelled)
- Buyer authorization controls

### Invoice Processing
- Vendor-initiated invoice creation
- Automatic PO matching and validation
- Amount verification against purchase orders
- Due date calculation based on payment terms
- Invoice status tracking (pending, paid, disputed)
- Overdue invoice detection

### Payment Management
- Secure payment processing
- Payment tracking with timestamps
- Duplicate payment prevention
- Buyer-only payment authorization
- Payment history records

### Dispute Resolution
- Invoice dispute mechanism
- Collaborative dispute resolution
- Status restoration after resolution
- Buyer and vendor authorization

## Technical Specifications

### Blockchain
- **Platform**: Stacks Blockchain
- **Language**: Clarity (Version 3)
- **Epoch**: Latest

### Data Structures

#### Vendors
- `vendor-id` (uint): Unique identifier
- `vendor-address` (principal): Blockchain address
- `vendor-name` (string-ascii 100): Vendor name
- `contact-email` (string-ascii 100): Contact email
- `is-active` (bool): Active status
- `created-at` (uint): Creation block height

#### Purchase Orders
- `po-id` (uint): Unique identifier
- `vendor-id` (uint): Associated vendor
- `buyer` (principal): Buyer address
- `amount` (uint): Order amount
- `description` (string-ascii 500): Order description
- `payment-terms-days` (uint): Payment due period
- `status` (string-ascii 20): Order status
- `created-at` (uint): Creation block height
- `approved-at` (optional uint): Approval block height

#### Invoices
- `invoice-id` (uint): Unique identifier
- `po-id` (uint): Associated purchase order
- `vendor-id` (uint): Associated vendor
- `amount` (uint): Invoice amount
- `description` (string-ascii 500): Invoice description
- `due-date` (uint): Payment due block height
- `status` (string-ascii 20): Invoice status
- `created-at` (uint): Creation block height
- `paid-at` (optional uint): Payment block height

#### Payments
- `invoice-id` (uint): Associated invoice
- `payer` (principal): Payer address
- `amount` (uint): Payment amount
- `payment-date` (uint): Payment block height

### Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | err-owner-only | Operation restricted to contract owner |
| u101 | err-not-found | Resource not found |
| u102 | err-unauthorized | Unauthorized access attempt |
| u103 | err-already-exists | Resource already exists |
| u104 | err-invalid-amount | Invalid amount specified |
| u105 | err-invalid-status | Invalid status for operation |
| u106 | err-po-mismatch | Purchase order mismatch |
| u107 | err-payment-overdue | Payment is overdue |
| u108 | err-already-paid | Invoice already paid |

## Installation

### Prerequisites
- [Clarinet](https://github.com/hirosystems/clarinet) (latest version)
- [Node.js](https://nodejs.org/) (v14 or higher)
- [Git](https://git-scm.com/)

### Setup

1. Clone the repository:
```bash
git clone <repository-url>
cd VendorStack
```

2. Navigate to the contract directory:
```bash
cd VendorStack_contract
```

3. Install dependencies:
```bash
npm install
```

4. Verify the installation:
```bash
clarinet --version
```

## Usage Examples

### Registering a Vendor

```clarity
(contract-call? .VendorStack register-vendor
    'ST1PQHQKV0RJXZFY1DGX8MNSNYVE3VGZJSRTPGZGM
    "Acme Corporation"
    "contact@acme.com"
)
;; Returns: (ok u1)
```

### Creating a Purchase Order

```clarity
(contract-call? .VendorStack create-purchase-order
    u1                          ;; vendor-id
    u1000000                    ;; amount (1 STX in microSTX)
    "Office supplies Q1 2024"   ;; description
    u144                        ;; payment-terms-days (approx 1 day in blocks)
)
;; Returns: (ok u1)
```

### Approving a Purchase Order

```clarity
(contract-call? .VendorStack approve-purchase-order u1)
;; Returns: (ok true)
```

### Creating an Invoice

```clarity
(contract-call? .VendorStack create-invoice
    u1                          ;; po-id
    u1000000                    ;; amount (must match PO)
    "Invoice for office supplies - PO #1"
)
;; Returns: (ok u1)
```

### Paying an Invoice

```clarity
(contract-call? .VendorStack pay-invoice u1)
;; Returns: (ok true)
```

### Checking Invoice Status

```clarity
(contract-call? .VendorStack get-invoice u1)
;; Returns: Invoice details including status

(contract-call? .VendorStack is-invoice-overdue u1)
;; Returns: true or false
```

### Disputing an Invoice

```clarity
(contract-call? .VendorStack dispute-invoice u1)
;; Returns: (ok true)
```

### Resolving a Dispute

```clarity
(contract-call? .VendorStack resolve-invoice-dispute u1)
;; Returns: (ok true)
```

## Contract Functions Documentation

### Read-Only Functions

#### `get-vendor (vendor-id uint)`
Retrieves vendor details by ID.
- **Parameters**: `vendor-id` - Vendor identifier
- **Returns**: Optional vendor record
- **Access**: Public

#### `get-vendor-id-by-address (vendor-address principal)`
Looks up vendor ID by blockchain address.
- **Parameters**: `vendor-address` - Vendor's principal address
- **Returns**: Optional vendor ID
- **Access**: Public

#### `get-purchase-order (po-id uint)`
Retrieves purchase order details by ID.
- **Parameters**: `po-id` - Purchase order identifier
- **Returns**: Optional purchase order record
- **Access**: Public

#### `get-invoice (invoice-id uint)`
Retrieves invoice details by ID.
- **Parameters**: `invoice-id` - Invoice identifier
- **Returns**: Optional invoice record
- **Access**: Public

#### `get-payment (invoice-id uint)`
Retrieves payment details for an invoice.
- **Parameters**: `invoice-id` - Invoice identifier
- **Returns**: Optional payment record
- **Access**: Public

#### `is-invoice-overdue (invoice-id uint)`
Checks if an invoice is past its due date.
- **Parameters**: `invoice-id` - Invoice identifier
- **Returns**: Boolean (true if overdue and unpaid)
- **Access**: Public

#### `get-nonces ()`
Returns current ID counters for tracking purposes.
- **Returns**: Object with vendor-nonce, po-nonce, invoice-nonce
- **Access**: Public

### Public Functions

#### `register-vendor (vendor-address principal, vendor-name string-ascii, contact-email string-ascii)`
Registers a new vendor in the system.
- **Parameters**:
  - `vendor-address` - Vendor's blockchain address
  - `vendor-name` - Vendor company name (max 100 chars)
  - `contact-email` - Contact email (max 100 chars)
- **Returns**: `(ok vendor-id)` or error
- **Authorization**: Anyone can register
- **Validations**: Address must not already exist

#### `update-vendor-status (vendor-id uint, is-active bool)`
Activates or deactivates a vendor.
- **Parameters**:
  - `vendor-id` - Vendor identifier
  - `is-active` - New status
- **Returns**: `(ok true)` or error
- **Authorization**: Contract owner or vendor themselves
- **Validations**: Vendor must exist

#### `create-purchase-order (vendor-id uint, amount uint, description string-ascii, payment-terms-days uint)`
Creates a new purchase order.
- **Parameters**:
  - `vendor-id` - Target vendor ID
  - `amount` - Order amount (in microSTX)
  - `description` - Order details (max 500 chars)
  - `payment-terms-days` - Payment due period in blocks
- **Returns**: `(ok po-id)` or error
- **Authorization**: Anyone (becomes the buyer)
- **Validations**: Amount > 0, vendor exists and is active

#### `approve-purchase-order (po-id uint)`
Approves a pending purchase order.
- **Parameters**: `po-id` - Purchase order identifier
- **Returns**: `(ok true)` or error
- **Authorization**: Buyer only
- **Validations**: PO must be pending

#### `create-invoice (po-id uint, amount uint, description string-ascii)`
Creates an invoice for an approved purchase order.
- **Parameters**:
  - `po-id` - Purchase order identifier
  - `amount` - Invoice amount
  - `description` - Invoice details (max 500 chars)
- **Returns**: `(ok invoice-id)` or error
- **Authorization**: Vendor only
- **Validations**: PO approved, amount matches PO, vendor authorized

#### `pay-invoice (invoice-id uint)`
Pays a pending invoice.
- **Parameters**: `invoice-id` - Invoice identifier
- **Returns**: `(ok true)` or error
- **Authorization**: Buyer only
- **Validations**: Invoice pending, buyer authorized

#### `cancel-purchase-order (po-id uint)`
Cancels a pending purchase order.
- **Parameters**: `po-id` - Purchase order identifier
- **Returns**: `(ok true)` or error
- **Authorization**: Buyer only
- **Validations**: PO must be pending

#### `dispute-invoice (invoice-id uint)`
Disputes a pending invoice.
- **Parameters**: `invoice-id` - Invoice identifier
- **Returns**: `(ok true)` or error
- **Authorization**: Buyer only
- **Validations**: Invoice must be pending

#### `resolve-invoice-dispute (invoice-id uint)`
Resolves a disputed invoice.
- **Parameters**: `invoice-id` - Invoice identifier
- **Returns**: `(ok true)` or error
- **Authorization**: Buyer or vendor
- **Validations**: Invoice must be disputed

## Deployment Guide

### Testing Locally

1. Start a local Clarinet console:
```bash
cd VendorStack_contract
clarinet console
```

2. Run contract tests:
```bash
clarinet test
```

### Deploying to Testnet

1. Configure your wallet in `settings/Testnet.toml`

2. Check the deployment plan:
```bash
clarinet deployment generate --testnet
```

3. Deploy to testnet:
```bash
clarinet deployment apply --testnet
```

### Deploying to Mainnet

1. Configure your wallet in `settings/Mainnet.toml`

2. Generate deployment plan:
```bash
clarinet deployment generate --mainnet
```

3. Review the plan carefully

4. Deploy to mainnet:
```bash
clarinet deployment apply --mainnet
```

### Network Configuration Files

- **Devnet**: `settings/Devnet.toml`
- **Testnet**: `settings/Testnet.toml`
- **Mainnet**: `settings/Mainnet.toml`

## Security Notes

### Access Controls

1. **Vendor Registration**: Open to all users, but each address can only register once
2. **Purchase Orders**: Any user can create POs; only buyers can approve/cancel
3. **Invoices**: Only vendors can create; only buyers can pay or dispute
4. **Vendor Status**: Only contract owner or vendor can modify status

### Validation Rules

1. **Amount Matching**: Invoice amounts must exactly match PO amounts
2. **Status Verification**: All state transitions validate current status
3. **Authorization Checks**: Every sensitive operation verifies caller identity
4. **Duplicate Prevention**: Prevents duplicate vendor registration and double payments

### Best Practices

1. **Verify PO Details**: Buyers should carefully review POs before approval
2. **Check Due Dates**: Monitor invoice due dates to avoid overdue status
3. **Validate Invoices**: Ensure invoice amounts and descriptions match POs
4. **Dispute Resolution**: Use dispute mechanism for any discrepancies
5. **Active Vendors Only**: System enforces that only active vendors can receive POs

### Known Limitations

1. **No STX Transfers**: Contract tracks payment status but does not handle actual STX transfers (implement separately)
2. **Single Payment**: Each invoice can only be paid once in full
3. **No Partial Payments**: Contract does not support split or partial payments
4. **Immutable Records**: Once created, vendor/PO/invoice details cannot be edited
5. **Block Height Timing**: Payment terms use block heights (~10 min per block on Stacks)

### Audit Recommendations

Before production use, consider:
- Professional smart contract audit
- Comprehensive test suite implementation
- Integration with STX payment mechanisms
- Multi-signature approval for high-value transactions
- Event emission for off-chain monitoring

## Development

### Project Structure

```
VendorStack/
├── VendorStack_contract/
│   ├── contracts/
│   │   └── VendorStack.clar       # Main contract
│   ├── settings/
│   │   ├── Devnet.toml
│   │   ├── Testnet.toml
│   │   └── Mainnet.toml
│   ├── tests/                     # Test files (create as needed)
│   ├── Clarinet.toml              # Project configuration
│   ├── package.json
│   └── tsconfig.json
└── README.md
```

### Testing

Create comprehensive tests covering:
- Vendor registration and management
- Purchase order lifecycle
- Invoice creation and payment
- Authorization checks
- Error conditions
- Edge cases

### Contributing

1. Fork the repository
2. Create a feature branch
3. Write tests for new functionality
4. Ensure all tests pass
5. Submit a pull request

## License

Specify your license here (e.g., MIT, Apache 2.0, etc.)

## Support

For issues, questions, or contributions:
- Open an issue in the repository
- Review existing documentation
- Check Clarity language documentation at [clarity-lang.org](https://clarity-lang.org/)

## Version History

- **v1.0.0**: Initial release
  - Vendor management system
  - Purchase order creation and approval
  - Invoice processing and payment tracking
  - Dispute resolution mechanism
  - Payment terms enforcement

---

Built with Clarity on the Stacks blockchain for transparent, secure vendor management.
