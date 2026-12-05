package com.example.bank;

import jakarta.persistence.*;
import java.math.BigDecimal;
import java.time.Instant;

@Entity
@Table(name = "transactions")
public class Txn {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY)
    public Long id;
    public String fromAccount;
    public String toAccount; // account number, or biller name for bills
    @Column(nullable = false, precision = 19, scale = 2)
    public BigDecimal amount;
    public String type; // TRANSFER or BILL
    public Instant createdAt = Instant.now();
}
