# Supply Chain Quality Assurance and Supplier Verification System

## Overview

A comprehensive Clarity smart contract for managing supplier lifecycle, conducting quality assessments, issuing certifications, and maintaining supplier performance records with verification workflows on the Stacks blockchain.

## Contract Purpose

This contract enables organizations to:
- Register and manage suppliers in a decentralized registry
- Conduct multi-dimensional quality assessments by authorized evaluators
- Issue and revoke certifications based on performance metrics
- Track supplier performance history and compliance records
- Maintain transparent verification workflows for supply chain quality assurance

## Key Features

### Supplier Management
- Onboard new suppliers with company details and contact information
- Track operational status (active, suspended, inactive)
- Maintain cumulative performance metrics and assessment history
- Support emergency suspension capabilities for compliance issues

### Quality Assessment System
- Multi-dimensional scoring: product quality, regulatory compliance, delivery performance
- Composite score calculation with automatic averaging
- Authorized evaluator system with role-based access control
- Comprehensive assessment records with evaluator notes and timestamps

### Certification Framework
- Performance-based certification issuance with configurable thresholds
- Time-bound certifications with expiration tracking
- Multiple certification types per supplier (up to 10 active certifications)
- Certification revocation capabilities for compliance violations

### Performance Tracking
- Automatic recalculation of cumulative average scores
- Assessment history retention (up to 50 assessments per supplier)
- Real-time performance validation against custom thresholds
- Block height tracking for all transactions

## Contract Architecture

### Data Structures

#### Supplier Registry
Stores comprehensive supplier information including:
- Company name and contact details
- Registration block height
- Operational status
- Completed assessment count
- Cumulative average score
- Most recent assessment block
- Active certifications list

#### Assessment Records
Maintains detailed quality assessment data:
- Supplier identifier
- Evaluator principal
- Evaluation block height
- Individual score metrics (quality, compliance, delivery)
- Composite overall score
- Assessor notes
- Verification status

#### Certification Registry
Tracks certification lifecycle:
- Issuance and expiration block heights
- Issuing authority
- Certification status (valid, revoked)

### Access Control

#### Contract Owner
Full administrative privileges including:
- Granting and revoking evaluator authorization
- Updating certification thresholds
- Modifying supplier operational status
- Issuing and revoking certifications
- Emergency supplier suspension

#### Authorized Evaluators
Designated assessors with permissions to:
- Record quality assessments for active suppliers
- Submit evaluation notes and scoring

## Public Functions

### Administrative Functions

#### grant-assessor-authorization
```clarity
(grant-assessor-authorization (evaluator-address principal))
```
Authorizes a principal to conduct quality assessments.

**Access**: Contract owner only  
**Parameters**:
- evaluator-address: Principal address to authorize

**Returns**: (ok true) on success

#### revoke-assessor-authorization
```clarity
(revoke-assessor-authorization (evaluator-address principal))
```
Removes assessment authorization from a principal.

**Access**: Contract owner only  
**Parameters**:
- evaluator-address: Principal address to revoke

**Returns**: (ok true) on success

#### update-minimum-certification-threshold
```clarity
(update-minimum-certification-threshold (new-threshold-score uint))
```
Updates the minimum average score required for certification.

**Access**: Contract owner only  
**Parameters**:
- new-threshold-score: Score value (0-100)

**Returns**: (ok true) on success

### Supplier Management Functions

#### onboard-new-supplier
```clarity
(onboard-new-supplier (company-name (string-ascii 100)) (contact-details (string-ascii 200)))
```
Registers a new supplier in the system.

**Access**: Public  
**Parameters**:
- company-name: Supplier company name (1-100 characters)
- contact-details: Contact information (1-200 characters)

**Returns**: (ok supplier-id) on success

**Validations**:
- Company name must be unique
- Company name and contact details must be non-empty
- Contact details must not exceed 200 characters

#### modify-supplier-operational-status
```clarity
(modify-supplier-operational-status (supplier-identifier uint) (updated-status (string-ascii 20)))
```
Changes supplier operational status.

**Access**: Contract owner only  
**Parameters**:
- supplier-identifier: Supplier ID
- updated-status: New status ("active", "suspended", or "inactive")

**Returns**: (ok true) on success

#### emergency-supplier-suspension
```clarity
(emergency-supplier-suspension (supplier-identifier uint))
```
Immediately suspends a supplier for urgent compliance issues.

**Access**: Contract owner only  
**Parameters**:
- supplier-identifier: Supplier ID

**Returns**: (ok true) on success

### Assessment Functions

#### record-quality-assessment
```clarity
(record-quality-assessment 
    (supplier-identifier uint) 
    (product-quality-metric uint) 
    (regulatory-compliance-metric uint) 
    (delivery-performance-metric uint)
    (evaluation-notes (string-ascii 500)))
```
Records a comprehensive quality assessment for a supplier.

**Access**: Authorized evaluators only  
**Parameters**:
- supplier-identifier: Supplier ID
- product-quality-metric: Product quality score (0-100)
- regulatory-compliance-metric: Compliance score (0-100)
- delivery-performance-metric: Delivery performance score (0-100)
- evaluation-notes: Assessment notes (1-500 characters)

**Returns**: (ok assessment-id) on success

**Validations**:
- Supplier must exist and be in "active" status
- All scores must be between 0-100
- Evaluation notes must be non-empty and not exceed 500 characters
- Caller must be an authorized evaluator

**Effects**:
- Creates new assessment record
- Updates supplier's cumulative average score
- Increments supplier's completed assessment count
- Appends assessment ID to supplier's history

### Certification Functions

#### grant-supplier-certification
```clarity
(grant-supplier-certification 
    (supplier-identifier uint) 
    (certification-name (string-ascii 50)))
```
Issues a certification to a qualifying supplier.

**Access**: Contract owner only  
**Parameters**:
- supplier-identifier: Supplier ID
- certification-name: Certification type name (1-50 characters)

**Returns**: (ok true) on success

**Requirements**:
- Supplier must be in "active" status
- Supplier must have at least 3 completed assessments
- Supplier's cumulative average score must meet minimum threshold
- Certification name must be non-empty and not exceed 50 characters
- Supplier can have maximum 10 active certifications

**Effects**:
- Creates certification record with expiration date
- Adds certification to supplier's active certifications list

#### revoke-supplier-certification
```clarity
(revoke-supplier-certification 
    (supplier-identifier uint) 
    (certification-name (string-ascii 50)))
```
Revokes a previously issued certification.

**Access**: Contract owner only  
**Parameters**:
- supplier-identifier: Supplier ID
- certification-name: Certification type name

**Returns**: (ok true) on success

## Read-Only Functions

### retrieve-supplier-information
```clarity
(retrieve-supplier-information (supplier-identifier uint))
```
Returns complete supplier registry data.

**Returns**: (optional supplier-record)

### lookup-supplier-by-company-name
```clarity
(lookup-supplier-by-company-name (company-name (string-ascii 100)))
```
Retrieves supplier information by company name.

**Returns**: (optional supplier-record)

### retrieve-assessment-details
```clarity
(retrieve-assessment-details (assessment-identifier uint))
```
Returns complete assessment record data.

**Returns**: (optional assessment-record)

### retrieve-supplier-assessment-list
```clarity
(retrieve-supplier-assessment-list (supplier-identifier uint))
```
Returns list of all assessment IDs for a supplier.

**Returns**: (optional assessment-history)

### verify-active-certification
```clarity
(verify-active-certification 
    (supplier-identifier uint) 
    (certification-name (string-ascii 50)))
```
Checks if a certification is currently valid and not expired.

**Returns**: bool

### retrieve-certification-details
```clarity
(retrieve-certification-details 
    (supplier-identifier uint) 
    (certification-name (string-ascii 50)))
```
Returns complete certification record data.

**Returns**: (optional certification-record)

### check-assessor-authorization-status
```clarity
(check-assessor-authorization-status (evaluator-address principal))
```
Verifies if a principal is authorized to conduct assessments.

**Returns**: bool

### retrieve-contract-configuration
```clarity
(retrieve-contract-configuration)
```
Returns current contract configuration parameters.

**Returns**: Configuration object containing:
- contract-owner-address
- next-available-supplier-id
- next-available-assessment-id
- minimum-score-for-certification
- certification-duration-blocks

### generate-supplier-performance-summary
```clarity
(generate-supplier-performance-summary (supplier-identifier uint))
```
Generates comprehensive performance summary for a supplier.

**Returns**: (optional summary-object) containing:
- supplier-id
- company-name
- operational-status
- average-performance-score
- total-completed-assessments
- last-evaluation-block
- current-certifications

### validate-supplier-performance-threshold
```clarity
(validate-supplier-performance-threshold (supplier-identifier uint) (minimum-score-requirement uint))
```
Checks if supplier meets a custom performance threshold.

**Returns**: bool

## Error Codes

| Code | Constant | Description |
|------|----------|-------------|
| u100 | ERR-UNAUTHORIZED-ACCESS | Caller lacks required permissions |
| u101 | ERR-SUPPLIER-NOT-FOUND | Supplier ID does not exist |
| u102 | ERR-SUPPLIER-ALREADY-REGISTERED | Company name already registered |
| u103 | ERR-INVALID-QUALITY-SCORE | Score outside valid range (0-100) |
| u104 | ERR-ASSESSMENT-NOT-FOUND | Assessment or certification not found |
| u105 | ERR-SUPPLIER-SUSPENDED-STATUS | Operation invalid for suspended supplier |
| u106 | ERR-INVALID-STATUS-VALUE | Invalid status value provided |
| u107 | ERR-INSUFFICIENT-ASSESSMENT-COUNT | Insufficient assessments for certification |
| u108 | ERR-CERTIFICATION-EXPIRED | Certification has expired |
| u109 | ERR-INVALID-INPUT-DATA | Input validation failed |
| u110 | ERR-INVALID-PRINCIPAL-ADDRESS | Invalid principal address provided |

## Configuration Parameters

### Certification Threshold
- Default: 80 (out of 100)
- Configurable via: update-minimum-certification-threshold

### Certification Validity Duration
- Default: 8760 blocks (approximately 1 year assuming 1 hour per block)
- Currently hardcoded, can be made configurable if needed

### Assessment History Limit
- Maximum: 50 assessments per supplier

### Active Certifications Limit
- Maximum: 10 concurrent certifications per supplier