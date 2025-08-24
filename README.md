# Pesticide Usage Tracking System

A comprehensive blockchain-based system for tracking pesticide usage in agriculture to ensure food safety compliance and regulatory transparency.

## Overview

This system provides end-to-end tracking of pesticide applications from field to consumer, ensuring compliance with food safety regulations and enabling transparent reporting for regulatory bodies and consumers.

## System Components

### 1. Core Pesticide Application Contract (`pesticide-application.clar`)
- Records chemical applications with detailed metadata
- Tracks dosage, application dates, and methods
- Links applications to specific crops and fields
- Maintains applicator certification records

### 2. Compliance Monitoring Contract (`compliance-monitoring.clar`)
- Monitors pre-harvest interval (PHI) compliance
- Calculates safe harvest dates based on pesticide applications
- Tracks maximum residue limits (MRL) compliance
- Generates compliance alerts and warnings

### 3. Residue Testing Contract (`residue-testing.clar`)
- Records laboratory test results for pesticide residues
- Manages safety certifications and approvals
- Tracks testing methodologies and standards
- Links test results to specific batches and lots

### 4. Regulatory Reporting Contract (`regulatory-reporting.clar`)
- Generates standardized reports for regulatory bodies
- Manages inspection records and findings
- Tracks regulatory compliance status
- Handles violation reporting and remediation

### 5. Consumer Information Contract (`consumer-info.clar`)
- Provides transparent access to safety information
- Manages product labeling and certification data
- Tracks supply chain transparency
- Enables consumer verification of safety claims

## Key Features

### Chemical Application Recording
- Comprehensive pesticide application logging
- Dosage tracking with precision measurements
- Application method and equipment documentation
- Weather conditions and environmental factors

### Pre-Harvest Interval Compliance
- Automated PHI calculation and monitoring
- Safe harvest date determination
- Compliance status tracking
- Alert system for potential violations

### Residue Testing Integration
- Laboratory result integration
- Multi-residue testing support
- Certification workflow management
- Quality assurance protocols

### Regulatory Compliance
- Automated report generation
- Inspection support and documentation
- Violation tracking and remediation
- Audit trail maintenance

### Consumer Transparency
- Public access to safety information
- Certification verification
- Supply chain traceability
- Safety claim validation

## Data Types and Structures

### Application Record
```clarity
{
  application-id: uint,
  crop-id: uint,
  field-id: uint,
  pesticide-name: (string-ascii 100),
  active-ingredient: (string-ascii 100),
  dosage-amount: uint,
  dosage-unit: (string-ascii 20),
  application-date: uint,
  application-method: (string-ascii 50),
  applicator-id: principal,
  phi-days: uint,
  mrl-limit: uint,
  weather-conditions: (string-ascii 200)
}
